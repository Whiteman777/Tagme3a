"""Scrape → raw snapshot → staging → offers/price-history pipeline (M2)."""

import hashlib
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

import httpx
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.logging import logger
from app.models.catalog import Merchant, Offer, PriceHistory, Product
from app.models.scraping import (
    MatchStatus,
    ParseStatus,
    RawSnapshot,
    RunStatus,
    ScraperRun,
    StagingListing,
)
from app.scrapers.base import FetchResult, ScraperThrottledError
from app.scrapers.product_specs import (
    extract_official_spec_url,
    extract_product_specs,
    is_official_manufacturer_url,
)
from app.scrapers.registry import get_scraper
from app.services.matcher import ensure_product_embeddings, infer_category, match_listing
from app.services.spec_enrichment import (
    is_public_product_url,
    merge_missing_specs,
    needs_manufacturer_specs,
    needs_spec_enrichment,
)

_MAX_PRODUCT_SPEC_ENRICHMENTS_PER_RUN = 20


@dataclass(frozen=True)
class ProductSpecEnrichmentResult:
    attempted: int
    checked: int
    blocked: int
    fetch_failures: int
    throttled_responses: int
    errors: tuple[str, ...]
    paused: bool


def _finish_run(run: ScraperRun, started: datetime) -> None:
    now = datetime.now(UTC)
    run.finished_at = now
    run.duration_ms = int((now - started).total_seconds() * 1000)


async def _enrich_pending_products(
    db: AsyncSession,
    merchant: Merchant,
    scraper,
    client: httpx.AsyncClient,
    *,
    limit: int,
) -> ProductSpecEnrichmentResult:
    if limit <= 0:
        return ProductSpecEnrichmentResult(0, 0, 0, 0, 0, (), False)
    products = (
        await db.scalars(
            select(Product)
            .where(
                or_(
                    Product.specs_enrichment_status.in_(("pending", "failed")),
                    Product.manufacturer_specs_status.in_(("pending", "failed")),
                ),
                Product.id.in_(
                    select(StagingListing.product_id)
                    .where(
                        StagingListing.product_id.is_not(None),
                        StagingListing.merchant_id == merchant.id,
                    )
                    .distinct()
                ),
            )
            .order_by(Product.id)
        )
    ).all()
    batch: list[tuple[Product, str | None]] = []
    for product in products:
        needs_retailer_specs = needs_spec_enrichment(product)
        needs_manufacturer = needs_manufacturer_specs(product)
        if not needs_retailer_specs and not needs_manufacturer:
            continue
        product_url = await db.scalar(
            select(StagingListing.url)
            .where(
                StagingListing.product_id == product.id,
                StagingListing.merchant_id == merchant.id,
            )
            .order_by(StagingListing.updated_at.desc())
            .limit(1)
        )
        needs_retailer_page = needs_retailer_specs or (
            needs_manufacturer and not product.manufacturer_specs_url
        )
        if product_url or not needs_retailer_page:
            batch.append((product, product_url))
        if len(batch) >= limit:
            break

    attempted = 0
    checked = 0
    blocked = 0
    fetch_failures = 0
    throttled_responses = 0
    errors: list[str] = []
    paused = False

    for product, product_url in batch:
        attempted += 1
        product_checked = False
        needs_retailer_specs = needs_spec_enrichment(product)
        needs_manufacturer = needs_manufacturer_specs(product)
        needs_retailer_page = needs_retailer_specs or (
            needs_manufacturer and not product.manufacturer_specs_url
        )
        if needs_retailer_page:
            assert product_url is not None
            product.specs_enrichment_attempted_at = datetime.now(UTC)
            if not is_public_product_url(product_url, merchant.base_url):
                if needs_retailer_specs:
                    product.specs_enrichment_status = "blocked"
                    product.specs_source_url = product_url
                if needs_manufacturer:
                    product.manufacturer_specs_status = "blocked"
                    product.manufacturer_specs_attempted_at = datetime.now(UTC)
                blocked += 1
                continue
            try:
                detail = await scraper.fetch(
                    product_url,
                    client,
                    follow_redirects=False,
                )
                if not is_public_product_url(detail.url, merchant.base_url):
                    raise PermissionError("product page resolved outside the merchant domain")
                if needs_retailer_specs:
                    product.specs = merge_missing_specs(
                        product.specs or {},
                        extract_product_specs(detail.html, product.category),
                    )
                    product.specs_enrichment_status = "checked"
                    product.specs_enrichment_attempted_at = detail.fetched_at
                    product.specs_source_url = detail.url
                if needs_manufacturer and not product.manufacturer_specs_url:
                    product.manufacturer_specs_url = extract_official_spec_url(
                        detail.html,
                        brand=product.brand or "",
                        model=product.model or "",
                        page_url=detail.url,
                    )
                    if product.manufacturer_specs_url is None:
                        product.manufacturer_specs_status = "unavailable"
                        product.manufacturer_specs_attempted_at = detail.fetched_at
                product_checked = True
            except ScraperThrottledError as exc:
                if needs_retailer_specs:
                    product.specs_enrichment_status = "failed"
                if needs_manufacturer:
                    product.manufacturer_specs_status = "failed"
                    product.manufacturer_specs_attempted_at = datetime.now(UTC)
                fetch_failures += 1
                throttled_responses += exc.throttled_responses
                errors.append(f"specs throttled {product_url}: {exc}")
                logger.warning(
                    "product_spec_enrichment_paused",
                    merchant=merchant.key,
                    url=product_url,
                    status=exc.status_code,
                    retry_after_seconds=exc.retry_after_seconds,
                )
                paused = True
                break
            except PermissionError as exc:
                if needs_retailer_specs:
                    product.specs_enrichment_status = "blocked"
                    product.specs_source_url = product_url
                if needs_manufacturer:
                    product.manufacturer_specs_status = "blocked"
                    product.manufacturer_specs_attempted_at = datetime.now(UTC)
                blocked += 1
                logger.info(
                    "product_spec_enrichment_disallowed",
                    merchant=merchant.key,
                    url=product_url,
                    error=str(exc),
                )
                continue
            except Exception as exc:  # noqa: BLE001 - preserve the scrape batch
                if needs_retailer_specs:
                    product.specs_enrichment_status = "failed"
                if needs_manufacturer:
                    product.manufacturer_specs_status = "failed"
                    product.manufacturer_specs_attempted_at = datetime.now(UTC)
                fetch_failures += 1
                errors.append(f"specs {product_url}: {exc}")
                logger.error(
                    "product_spec_enrichment_failed",
                    merchant=merchant.key,
                    url=product_url,
                    error=str(exc),
                )
                continue

        if needs_manufacturer_specs(product) and product.manufacturer_specs_url:
            manufacturer_url = product.manufacturer_specs_url
            if not is_official_manufacturer_url(manufacturer_url, product.brand or ""):
                product.manufacturer_specs_status = "blocked"
                product.manufacturer_specs_attempted_at = datetime.now(UTC)
                blocked += 1
            else:
                product.manufacturer_specs_attempted_at = datetime.now(UTC)
                try:
                    detail = await scraper.fetch(
                        manufacturer_url,
                        client,
                        follow_redirects=False,
                    )
                    if not is_official_manufacturer_url(detail.url, product.brand or ""):
                        raise PermissionError(
                            "manufacturer page resolved outside its official domain"
                        )
                    product.specs = merge_missing_specs(
                        product.specs or {},
                        extract_product_specs(detail.html, product.category),
                    )
                    product.manufacturer_specs_status = "checked"
                    product.manufacturer_specs_attempted_at = detail.fetched_at
                    product.specs_source_url = detail.url
                    product_checked = True
                except ScraperThrottledError as exc:
                    product.manufacturer_specs_status = "failed"
                    fetch_failures += 1
                    throttled_responses += exc.throttled_responses
                    errors.append(f"manufacturer specs throttled {manufacturer_url}: {exc}")
                    logger.warning(
                        "manufacturer_spec_enrichment_paused",
                        merchant=merchant.key,
                        url=manufacturer_url,
                        status=exc.status_code,
                        retry_after_seconds=exc.retry_after_seconds,
                    )
                    paused = True
                except PermissionError as exc:
                    product.manufacturer_specs_status = "blocked"
                    logger.info(
                        "manufacturer_spec_enrichment_disallowed",
                        merchant=merchant.key,
                        url=manufacturer_url,
                        error=str(exc),
                    )
                    blocked += 1
                except Exception as exc:  # noqa: BLE001 - preserve the scrape batch
                    product.manufacturer_specs_status = "failed"
                    fetch_failures += 1
                    errors.append(f"manufacturer specs {manufacturer_url}: {exc}")
                    logger.error(
                        "manufacturer_spec_enrichment_failed",
                        merchant=merchant.key,
                        url=manufacturer_url,
                        error=str(exc),
                    )

        if product_checked:
            checked += 1
        if paused:
            break

    result = ProductSpecEnrichmentResult(
        attempted=attempted,
        checked=checked,
        blocked=blocked,
        fetch_failures=fetch_failures,
        throttled_responses=throttled_responses,
        errors=tuple(errors),
        paused=paused,
    )
    logger.info(
        "product_spec_enrichment_complete",
        merchant=merchant.key,
        attempted=attempted,
        checked=checked,
        blocked=blocked,
        fetch_failures=fetch_failures,
    )
    return result


async def enrich_pending_product_specs(
    db: AsyncSession,
    merchant_key: str,
    *,
    limit: int = _MAX_PRODUCT_SPEC_ENRICHMENTS_PER_RUN,
    client: httpx.AsyncClient | None = None,
) -> ProductSpecEnrichmentResult:
    """Fetch one public product page for each incomplete matched product in a bounded batch."""
    merchant = await db.scalar(select(Merchant).where(Merchant.key == merchant_key))
    if merchant is None or not merchant.is_active:
        raise ValueError(f"Unknown or inactive merchant: {merchant_key}")
    scraper_type = get_scraper(merchant.adapter_key or merchant.key)
    scraper = scraper_type(
        delay=settings.SCRAPER_DELAY_SECONDS,
        timeout=settings.SCRAPER_TIMEOUT_SECONDS,
        max_retries=settings.SCRAPER_MAX_RETRIES,
        user_agents=tuple(scraper_type.user_agents or settings.SCRAPER_USER_AGENTS),
        client=client,
    )
    own_client = client is None
    http = client or httpx.AsyncClient(
        timeout=settings.SCRAPER_TIMEOUT_SECONDS,
        follow_redirects=True,
    )
    try:
        result = await _enrich_pending_products(
            db,
            merchant,
            scraper,
            http,
            limit=max(0, limit),
        )
        await db.commit()
        return result
    finally:
        if own_client:
            await http.aclose()


async def run_merchant(
    db: AsyncSession,
    merchant_key: str,
    *,
    html: str | None = None,
    url: str | None = None,
    client: httpx.AsyncClient | None = None,
) -> ScraperRun:
    """Scrape one merchant and stage its listings.

    Passing ``html`` skips all network I/O and stages a single snapshot, which
    keeps the pipeline testable and lets operators reparse a retained snapshot.
    Live runs iterate ``scraper.listing_urls()`` and any page URLs discovered in
    fetched HTML, so an adapter can cover several public pages without hardcoding
    every page number. ``html=`` mode remains a single-page, network-free path.
    """
    merchant = await db.scalar(select(Merchant).where(Merchant.key == merchant_key))
    if merchant is None or not merchant.is_active:
        raise ValueError(f"Unknown or inactive merchant: {merchant_key}")

    scraper_type = get_scraper(merchant.adapter_key or merchant.key)
    started = datetime.now(UTC)
    run = ScraperRun(merchant_id=merchant.id, started_at=started, status=RunStatus.PARTIAL)
    db.add(run)
    await db.flush()

    scraper = scraper_type(
        delay=0 if html is not None else settings.SCRAPER_DELAY_SECONDS,
        timeout=settings.SCRAPER_TIMEOUT_SECONDS,
        max_retries=settings.SCRAPER_MAX_RETRIES,
        user_agents=tuple(scraper_type.user_agents or settings.SCRAPER_USER_AGENTS),
        client=client,
    )
    await ensure_product_embeddings(db)
    if html is not None or url is not None:
        targets = [url or scraper_type.listings_url]
    else:
        targets = scraper.listing_urls()

    # Pages can be discovered from the HTML of earlier pages (Shopify pagination
    # links, Sigma's server-rendered page count). Process a queue instead of a
    # fixed list, with a seen-set so a broken page cannot create a fetch loop.
    pending = list(targets)
    seen_targets: set[str] = set()

    own_client = html is None and client is None
    http = client or (
        httpx.AsyncClient(timeout=settings.SCRAPER_TIMEOUT_SECONDS, follow_redirects=True)
        if own_client
        else None
    )

    total_found = 0
    total_matched = 0
    snapshots_new = 0
    throttled_responses = 0
    fetch_failures = 0
    parse_failures = 0
    failures: list[str] = []
    listing_queue_paused = False

    try:
        while pending:
            target = pending.pop(0)
            if target in seen_targets:
                continue
            seen_targets.add(target)
            try:
                if html is not None:
                    fetched = FetchResult(
                        url=target,
                        html=html,
                        status_code=200,
                        checksum=hashlib.sha256(html.encode("utf-8")).hexdigest(),
                        fetched_at=started,
                    )
                else:
                    assert http is not None
                    fetched = await scraper.fetch(target, http)
                throttled_responses += fetched.throttled_responses
            except ScraperThrottledError as exc:
                fetch_failures += 1
                throttled_responses += exc.throttled_responses
                failures.append(f"throttled {target}: {exc}")
                listing_queue_paused = True
                logger.warning(
                    "scrape_merchant_paused",
                    merchant=merchant_key,
                    url=target,
                    status=exc.status_code,
                    retry_after_seconds=exc.retry_after_seconds,
                    remaining_urls=len(pending),
                )
                break
            except Exception as exc:  # noqa: BLE001 - one page must not kill the batch
                fetch_failures += 1
                failures.append(f"fetch {target}: {exc}")
                logger.error(
                    "scrape_fetch_failed", merchant=merchant_key, url=target, error=str(exc)
                )
                continue

            if html is None:
                for extra in scraper.additional_pages(fetched.html, url=fetched.url):
                    if extra not in seen_targets:
                        pending.append(extra)

            existing = await db.scalar(
                select(RawSnapshot).where(
                    RawSnapshot.merchant_id == merchant.id,
                    RawSnapshot.url == fetched.url,
                    RawSnapshot.checksum == fetched.checksum,
                )
            )
            if existing is not None:
                logger.info("scrape_unchanged", merchant=merchant_key, url=fetched.url)
                continue

            snapshot = RawSnapshot(
                merchant_id=merchant.id,
                url=fetched.url,
                checksum=fetched.checksum,
                content=fetched.html,
                status_code=fetched.status_code,
                parse_status=ParseStatus.PENDING,
                fetched_at=fetched.fetched_at,
            )
            db.add(snapshot)
            await db.flush()

            try:
                listings = scraper.parse(fetched.html, url=fetched.url)
            except Exception as exc:  # noqa: BLE001 - record the failure as run health
                parse_failures += 1
                snapshot.parse_status = ParseStatus.FAILED
                snapshot.error = str(exc)
                snapshot.parsed_at = datetime.now(UTC)
                failures.append(f"parse {fetched.url}: {exc}")
                logger.error(
                    "scrape_parse_failed",
                    merchant=merchant_key,
                    url=fetched.url,
                    error=str(exc),
                )
                continue

            matched = 0
            for listing in listings:
                listing_category = infer_category(listing.title)
                result = await match_listing(
                    db,
                    listing.title,
                    brand=listing.brand,
                    model=listing.model,
                    category=listing_category,
                )
                staging = await db.scalar(
                    select(StagingListing).where(
                        StagingListing.merchant_id == merchant.id,
                        StagingListing.external_id == listing.external_id,
                    )
                )
                if staging is None:
                    staging = StagingListing(
                        merchant_id=merchant.id, external_id=listing.external_id
                    )
                    db.add(staging)

                staging.raw_snapshot_id = snapshot.id
                staging.raw_title = listing.title
                staging.normalized_name = listing.title
                staging.brand = listing.brand
                staging.model = listing.model
                staging.price_egp = listing.price_egp
                staging.currency = listing.currency
                staging.in_stock = listing.in_stock
                staging.url = listing.url

                manually_reviewed = staging.match_status in (
                    MatchStatus.MATCHED,
                    MatchStatus.REJECTED,
                )
                if manually_reviewed:
                    pass  # A reviewer's decision survives later scrapes.
                elif result.product is not None:
                    if result.product.image_url is None and listing.image_url:
                        result.product.image_url = listing.image_url
                    staging.product_id = result.product.id
                    staging.category = result.product.category
                    staging.match_status = MatchStatus.AUTO_MATCHED
                    staging.match_confidence = result.confidence
                    staging.suggested_product_id = None
                    staging.suggestion_confidence = None
                    staging.suggestion_reason = None
                    matched += 1
                else:
                    staging.category = listing_category
                    staging.match_status = MatchStatus.UNMATCHED
                    staging.match_confidence = None
                    staging.product_id = None
                    staging.suggested_product_id = (
                        result.suggestion.id if result.suggestion is not None else None
                    )
                    staging.suggestion_confidence = result.suggestion_confidence
                    staging.suggestion_reason = result.reason

            snapshot.parse_status = ParseStatus.PARSED
            snapshot.parsed_at = datetime.now(UTC)
            snapshots_new += 1
            total_found += len(listings)
            total_matched += matched

        if html is None and http is not None and not listing_queue_paused:
            enrichment = await _enrich_pending_products(
                db,
                merchant,
                scraper,
                http,
                limit=_MAX_PRODUCT_SPEC_ENRICHMENTS_PER_RUN,
            )
            fetch_failures += enrichment.fetch_failures
            throttled_responses += enrichment.throttled_responses
            failures.extend(enrichment.errors)
    finally:
        if own_client and http is not None:
            await http.aclose()

    run.listings_found = total_found
    run.listings_parsed = total_found
    run.snapshots_new = snapshots_new
    run.throttled_responses = throttled_responses
    run.fetch_failures = fetch_failures
    run.parse_failures = parse_failures
    if failures:
        run.status = RunStatus.FAILED if snapshots_new == 0 else RunStatus.PARTIAL
        run.error = "; ".join(failures)
    elif unmatched := total_found - total_matched:
        run.status = RunStatus.PARTIAL
        run.error = f"{unmatched} listing(s) need review"
    else:
        run.status = RunStatus.OK
    _finish_run(run, started)
    await db.commit()
    logger.info(
        "scrape_staged",
        merchant=merchant_key,
        pages=len(seen_targets),
        snapshots=snapshots_new,
        listings=total_found,
        matched=total_matched,
        throttled=throttled_responses,
        fetch_failures=fetch_failures,
        parse_failures=parse_failures,
        status=run.status.value,
    )
    return run


async def recompute_offers(db: AsyncSession, *, now: datetime | None = None) -> dict[str, int]:
    """Publish matched staging rows to offers and append price history on change."""
    now = now or datetime.now(UTC)
    stats = {"offers_created": 0, "offers_updated": 0, "history_added": 0, "ghosts_marked": 0}

    rows = (
        await db.execute(
            select(StagingListing, RawSnapshot.fetched_at)
            .join(RawSnapshot, StagingListing.raw_snapshot_id == RawSnapshot.id)
            .where(
                StagingListing.match_status.in_([MatchStatus.AUTO_MATCHED, MatchStatus.MATCHED]),
                StagingListing.product_id.is_not(None),
            )
            .order_by(RawSnapshot.fetched_at.asc(), StagingListing.id.asc())
        )
    ).all()

    seen_offer_ids: set[int] = set()
    for row, observed_at in rows:
        assert row.product_id is not None
        offer = await db.scalar(
            select(Offer).where(
                Offer.product_id == row.product_id, Offer.merchant_id == row.merchant_id
            )
        )
        if offer is None:
            offer = Offer(
                product_id=row.product_id,
                merchant_id=row.merchant_id,
                url=row.url,
                price_egp=row.price_egp,
                in_stock=row.in_stock,
                match_confidence=row.match_confidence,
                first_seen_at=observed_at,
                last_seen_at=observed_at,
            )
            db.add(offer)
            await db.flush()
            stats["offers_created"] += 1
            changed = True
        else:
            changed = offer.price_egp != row.price_egp or offer.in_stock != row.in_stock
            offer.price_egp = row.price_egp
            offer.url = row.url
            offer.in_stock = row.in_stock
            offer.match_confidence = row.match_confidence
            offer.last_seen_at = observed_at
            stats["offers_updated"] += 1

        seen_offer_ids.add(offer.id)
        if changed:
            db.add(
                PriceHistory(
                    offer_id=offer.id,
                    price_egp=row.price_egp,
                    in_stock=row.in_stock,
                    source="scraper",
                    captured_at=observed_at,
                )
            )
            stats["history_added"] += 1

    cutoff = now - timedelta(hours=settings.STALE_AFTER_HOURS)
    offers = (await db.scalars(select(Offer).where(Offer.in_stock.is_(True)))).all()
    for offer in offers:
        if offer.id in seen_offer_ids or offer.last_seen_at is None:
            continue
        seen = offer.last_seen_at
        if seen.tzinfo is None:
            seen = seen.replace(tzinfo=UTC)
        if seen >= cutoff:
            continue
        offer.in_stock = False
        db.add(
            PriceHistory(
                offer_id=offer.id,
                price_egp=offer.price_egp,
                in_stock=False,
                source="ghost",
                captured_at=now,
            )
        )
        stats["ghosts_marked"] += 1

    await db.commit()
    logger.info("recompute_complete", **stats)
    return stats
