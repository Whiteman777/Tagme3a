"""M2 ingestion tests: staging, dedupe, price-history policy, ghost inventory."""

from datetime import UTC, datetime, timedelta
from decimal import Decimal
from pathlib import Path

import httpx
from sqlalchemy import func, select
from sqlalchemy.orm import selectinload

from app.core.config import settings
from app.core.db import AsyncSession
from app.models.catalog import Offer, PriceHistory, Product, ProductCategory
from app.models.scraping import MatchStatus, ParseStatus, RawSnapshot, StagingListing
from app.scrapers.registry import get_scraper
from app.services.ingestion import (
    enrich_pending_product_specs,
    recompute_offers,
    run_merchant,
)
from app.services.pricing import is_eligible

FIXTURES = Path(__file__).parent / "fixtures"
SIGMA_HTML = (FIXTURES / "sigma_listing.html").read_text(encoding="utf-8")


async def test_run_merchant_stages_and_dedupes(db: AsyncSession, seeded: None) -> None:
    run = await run_merchant(db, "sigma", html=SIGMA_HTML)
    assert run.status.value == "ok"
    assert run.snapshots_new == 1
    assert run.listings_parsed == 2

    snapshots = (await db.scalars(select(RawSnapshot))).all()
    assert len(snapshots) == 1
    assert snapshots[0].parse_status == ParseStatus.PARSED

    rows = (await db.scalars(select(StagingListing).order_by(StagingListing.id))).all()
    assert len(rows) == 2
    assert all(row.match_status == MatchStatus.AUTO_MATCHED for row in rows)
    assert rows[0].product_id is not None

    repeated = await run_merchant(db, "sigma", html=SIGMA_HTML)
    assert repeated.snapshots_new == 0
    assert len((await db.scalars(select(RawSnapshot))).all()) == 1
    assert len((await db.scalars(select(StagingListing))).all()) == 2


async def test_ingestion_fills_only_missing_product_images(db: AsyncSession, seeded: None) -> None:
    product = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    assert product is not None
    with_image = SIGMA_HTML.replace(
        '<h3 class="product-title">AMD Ryzen 5 7600</h3>',
        '<h3 class="product-title">AMD Ryzen 5 7600</h3><img data-src="/media/ryzen-7600.webp">',
    )

    await run_merchant(db, "sigma", html=with_image)
    await db.refresh(product)
    assert product.image_url == "https://sigma-computer.com/media/ryzen-7600.webp"

    with_different_image = with_image.replace(
        "/media/ryzen-7600.webp", "/media/replacement.webp"
    ).replace("8,900", "8,750")
    await run_merchant(db, "sigma", html=with_different_image)
    await db.refresh(product)
    assert product.image_url == "https://sigma-computer.com/media/ryzen-7600.webp"


async def test_new_product_specs_are_fetched_once_and_cached(
    db: AsyncSession,
    seeded: None,
    monkeypatch,
) -> None:
    monkeypatch.setattr(settings, "SCRAPER_DELAY_SECONDS", 0)
    product = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    assert product is not None
    product.specs = {}
    product.specs_enrichment_status = "pending"

    listing_url = "https://sigma-computer.com/category/cpu"
    cpu_url = next(
        listing.url
        for listing in get_scraper("sigma")().parse(SIGMA_HTML, url=listing_url)
        if "Ryzen 5 7600" in listing.title
    )
    product_requests: list[str] = []
    listing_html = SIGMA_HTML

    def handler(request: httpx.Request) -> httpx.Response:
        nonlocal listing_html
        if request.url.path == "/robots.txt":
            return httpx.Response(200, text="User-agent: *\nAllow: /")
        if request.url.path == "/category/cpu":
            return httpx.Response(200, text=listing_html)
        product_requests.append(str(request.url))
        return httpx.Response(
            200,
            text="""
            <table>
              <tr><th>Socket</th><td>AM5</td></tr>
              <tr><th>TDP</th><td>65 W</td></tr>
            </table>
            """,
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        await run_merchant(db, "sigma", url=listing_url, client=client)
        await db.refresh(product)
        assert product.specs["socket"] == "AM5"
        assert product.specs["tdp"] == "65 W"
        assert product.specs_enrichment_status == "checked"
        assert product.specs_source_url == cpu_url
        assert product_requests.count(cpu_url) == 1

        listing_html = SIGMA_HTML.replace("8,900", "8,750")
        await run_merchant(db, "sigma", url=listing_url, client=client)

    assert product_requests.count(cpu_url) == 1


async def test_product_spec_enrichment_never_follows_redirects(
    db: AsyncSession,
    seeded: None,
    monkeypatch,
) -> None:
    monkeypatch.setattr(settings, "SCRAPER_DELAY_SECONDS", 0)
    products = (await db.scalars(select(Product))).all()
    for product in products:
        product.specs_enrichment_status = "checked"
    cpu = next(product for product in products if product.slug == "ryzen-5-7600")
    cpu.specs = {}
    cpu.specs_enrichment_status = "pending"

    listing_url = "https://sigma-computer.com/category/cpu"
    cpu_url = next(
        listing.url
        for listing in get_scraper("sigma")().parse(SIGMA_HTML, url=listing_url)
        if "Ryzen 5 7600" in listing.title
    )
    requested_urls: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path == "/robots.txt":
            return httpx.Response(200, text="User-agent: *\nAllow: /")
        requested_urls.append(str(request.url))
        if str(request.url) == listing_url:
            return httpx.Response(200, text=SIGMA_HTML)
        if str(request.url) == cpu_url:
            return httpx.Response(302, headers={"Location": "/cart"})
        return httpx.Response(404)

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        await run_merchant(db, "sigma", url=listing_url, client=client)

    assert requested_urls.count(cpu_url) == 1
    assert all("/cart" not in url for url in requested_urls)
    await db.refresh(cpu)
    assert cpu.specs_enrichment_status == "blocked"


async def test_spec_queue_can_be_drained_without_refetching_category_pages(
    db: AsyncSession,
    seeded: None,
    monkeypatch,
) -> None:
    monkeypatch.setattr(settings, "SCRAPER_DELAY_SECONDS", 0)
    products = (await db.scalars(select(Product))).all()
    for product in products:
        product.specs_enrichment_status = "checked"
    cpu = next(product for product in products if product.slug == "ryzen-5-7600")
    cpu.specs = {}
    cpu.specs_enrichment_status = "pending"
    await run_merchant(db, "sigma", html=SIGMA_HTML)

    product_url = next(
        listing.url
        for listing in get_scraper("sigma")().parse(
            SIGMA_HTML,
            url="https://sigma-computer.com/category/cpu",
        )
        if "Ryzen 5 7600" in listing.title
    )
    requested_urls: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path == "/robots.txt":
            return httpx.Response(200, text="User-agent: *\nAllow: /")
        requested_urls.append(str(request.url))
        return httpx.Response(
            200,
            text="<table><tr><th>Socket</th><td>AM5</td></tr>"
            "<tr><th>TDP</th><td>65 W</td></tr></table>",
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        result = await enrich_pending_product_specs(
            db,
            "sigma",
            limit=5,
            client=client,
        )

    assert result.attempted == 1
    assert result.checked == 1
    assert requested_urls == [product_url]
    await db.refresh(cpu)
    assert cpu.specs["socket"] == "AM5"


async def test_manufacturer_specs_fallback_is_cached_after_one_fetch(
    db: AsyncSession,
    seeded: None,
    monkeypatch,
) -> None:
    monkeypatch.setattr(settings, "SCRAPER_DELAY_SECONDS", 0)
    products = (await db.scalars(select(Product))).all()
    for product in products:
        product.specs_enrichment_status = "checked"
        product.manufacturer_specs_status = "checked"
    cpu = next(product for product in products if product.slug == "ryzen-5-7600")
    cpu.specs = {}
    cpu.specs_enrichment_status = "checked"
    cpu.manufacturer_specs_status = "pending"
    await run_merchant(db, "sigma", html=SIGMA_HTML)

    seller_url = next(
        listing.url
        for listing in get_scraper("sigma")().parse(
            SIGMA_HTML,
            url="https://sigma-computer.com/category/cpu",
        )
        if "Ryzen 5 7600" in listing.title
    )
    manufacturer_url = "https://www.amd.com/en/products/processors/ryzen-5-7600"
    requested_urls: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path == "/robots.txt":
            return httpx.Response(200, text="User-agent: *\nAllow: /")
        requested_urls.append(str(request.url))
        if str(request.url) == seller_url:
            return httpx.Response(
                200,
                text=f'<a href="{manufacturer_url}">AMD Ryzen 5 7600 specifications</a>',
            )
        if str(request.url) == manufacturer_url:
            return httpx.Response(
                200,
                text=(
                    "<table><tr><th>Socket</th><td>AM5</td></tr>"
                    "<tr><th>TDP</th><td>65 W</td></tr></table>"
                ),
            )
        return httpx.Response(404)

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        result = await enrich_pending_product_specs(
            db,
            "sigma",
            limit=5,
            client=client,
        )
        await db.refresh(cpu)
        assert cpu.manufacturer_specs_status == "checked"
        assert cpu.manufacturer_specs_url == manufacturer_url
        assert cpu.specs_source_url == manufacturer_url
        assert cpu.specs["socket"] == "AM5"
        assert cpu.specs["tdp"] == "65 W"
        assert result.attempted == 1
        assert result.checked == 1

        repeat = await enrich_pending_product_specs(
            db,
            "sigma",
            limit=5,
            client=client,
        )

    assert repeat.attempted == 0
    assert requested_urls == [seller_url, manufacturer_url]


async def test_compumarts_throttle_stops_remaining_collection_urls(
    db: AsyncSession, seeded: None
) -> None:
    requested_paths: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path == "/robots.txt":
            return httpx.Response(200, text="User-agent: *\nAllow: /")
        requested_paths.append(request.url.path)
        return httpx.Response(429, headers={"Retry-After": "0"})

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        run = await run_merchant(db, "compumarts", client=client)

    assert requested_paths == [
        "/collections/pc-parts-proccesor",
        "/collections/pc-parts-proccesor",
    ]
    assert run.fetch_failures == 1
    assert run.throttled_responses == 2
    assert run.status.value == "failed"


async def test_unmatched_listings_are_flagged_for_review(db: AsyncSession, seeded: None) -> None:
    review_html = SIGMA_HTML.replace(
        "AMD Ryzen 5 7600", "ASUS PRIME B840M-A-CSM Socket AM5 Motherboard"
    )
    run = await run_merchant(db, "sigma", html=review_html)

    assert run.status.value == "partial"
    rows = (await db.scalars(select(StagingListing).order_by(StagingListing.id))).all()
    assert rows[0].match_status == MatchStatus.UNMATCHED
    assert rows[0].product_id is None
    assert rows[0].category == ProductCategory.MOTHERBOARD
    assert rows[1].match_status == MatchStatus.AUTO_MATCHED


async def test_rejected_match_survives_a_later_scrape(db: AsyncSession, seeded: None) -> None:
    await run_merchant(db, "sigma", html=SIGMA_HTML)
    row = await db.scalar(select(StagingListing).where(StagingListing.external_id == "sigma-1"))
    assert row is not None
    row.match_status = MatchStatus.REJECTED
    row.product_id = None
    await db.flush()

    await run_merchant(db, "sigma", html=SIGMA_HTML.replace("8,900", "8,750"))
    await db.refresh(row)
    assert row.match_status == MatchStatus.REJECTED
    assert row.product_id is None


async def test_recompute_only_appends_history_on_change(db: AsyncSession, seeded: None) -> None:
    await run_merchant(db, "sigma", html=SIGMA_HTML)
    product = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    assert product is not None
    offer = await db.scalar(select(Offer).where(Offer.product_id == product.id))
    assert offer is not None

    first = await recompute_offers(db)
    assert first["offers_created"] == 0  # seeded catalog already has the offer
    assert first["offers_updated"] == 2
    assert first["history_added"] == 1  # the RTX fixture is out of stock; price is unchanged

    changed_html = SIGMA_HTML.replace("8,900", "8,750")
    await run_merchant(db, "sigma", html=changed_html)
    second = await recompute_offers(db)
    assert second["history_added"] == 1  # only the Ryzen price changed

    await db.refresh(offer)
    assert offer.price_egp == Decimal("8750.00")
    count = await db.scalar(
        select(func.count()).select_from(PriceHistory).where(PriceHistory.offer_id == offer.id)
    )
    assert count == 4  # 3 seeded points + 1 changed-price point


async def test_recompute_does_not_refresh_offer_from_old_snapshot(
    db: AsyncSession, seeded: None
) -> None:
    await run_merchant(db, "sigma", html=SIGMA_HTML)
    product = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    assert product is not None
    offer = await db.scalar(
        select(Offer)
        .options(selectinload(Offer.merchant))
        .where(Offer.product_id == product.id)
    )
    snapshot = await db.scalar(select(RawSnapshot))
    assert offer is not None and snapshot is not None

    fetched_at = datetime.now(UTC) - timedelta(days=5)
    snapshot.fetched_at = fetched_at
    offer.last_seen_at = datetime.now(UTC)  # simulate a prior recompute-time refresh
    await db.flush()

    await recompute_offers(db)
    await db.refresh(offer)

    assert offer.last_seen_at is not None
    assert offer.last_seen_at.replace(tzinfo=UTC) == fetched_at.replace(tzinfo=UTC)
    assert offer.in_stock is True
    assert not is_eligible(offer)


async def test_ghost_inventory_marks_stale_offers(db: AsyncSession, seeded: None) -> None:
    await run_merchant(db, "sigma", html=SIGMA_HTML)
    product = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    assert product is not None
    offer = await db.scalar(select(Offer).where(Offer.product_id == product.id))
    assert offer is not None

    now = datetime.now(UTC)
    offer.last_seen_at = now - timedelta(hours=48)
    rows = (await db.scalars(select(StagingListing))).all()
    for row in rows:
        row.match_status = MatchStatus.REJECTED  # nothing fresh for this product
    await db.flush()

    stats = await recompute_offers(db, now=now)
    assert stats["ghosts_marked"] == 1
    await db.refresh(offer)
    assert offer.in_stock is False

    ghost_point = await db.scalar(
        select(PriceHistory).where(
            PriceHistory.offer_id == offer.id, PriceHistory.source == "ghost"
        )
    )
    assert ghost_point is not None
    assert ghost_point.in_stock is False
