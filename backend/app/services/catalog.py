"""Catalog read/write service used by the v1 API."""

from datetime import datetime
from decimal import Decimal

from sqlalchemy import Select, case, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import joinedload

from app.models.catalog import Merchant, Offer, PriceHistory, Product, ProductCategory
from app.schemas.catalog import (
    BestOffer,
    OfferRead,
    PricePoint,
    ProductCreate,
    ProductDetail,
    ProductListItem,
    ProductPage,
    ProductUpdate,
    SortOption,
)
from app.services.freshness import as_utc, latest_verification
from app.services.freshness import is_stale as stale_price
from app.services.pricing import HIGH_CONFIDENCE, best_offer_reason, freshness_cutoff, rank_offers
from app.services.search import search_service

# VRAM is stored as a curated ``"8GB"`` string. Matching against the known
# discrete sizes keeps the filter portable across SQLite and PostgreSQL without
# casting arbitrary spec text (which would error on malformed merchant data).
VRAM_SIZES_GB = (4, 6, 8, 10, 12, 16, 20, 24, 32, 48)


class CatalogService:
    @staticmethod
    def _min_price_subquery():
        return (
            select(
                Offer.product_id.label("product_id"),
                func.min(Offer.price_egp).label("min_price"),
                func.max(Offer.price_egp).label("max_price"),
                func.count(Offer.id).label("offer_count"),
                func.max(Offer.last_seen_at).label("last_seen_at"),
            )
            .where(
                Offer.in_stock.is_(True),
                Offer.last_seen_at >= freshness_cutoff(),
                Offer.url != "",
                or_(
                    Offer.match_confidence.is_(None),
                    Offer.match_confidence >= HIGH_CONFIDENCE,
                ),
                Merchant.is_active.is_(True),
            )
            .join(Merchant, Merchant.id == Offer.merchant_id)
            .join(Product, Product.id == Offer.product_id)
            .where(
                or_(
                    Merchant.key != "2b",
                    Product.category == ProductCategory.LAPTOP,
                )
            )
            .group_by(Offer.product_id)
            .subquery()
        )

    @staticmethod
    def _to_item(
        product: Product,
        min_price: Decimal | None,
        count: int,
        last_seen_at: datetime | None = None,
        max_price: Decimal | None = None,
    ) -> ProductListItem:
        verified = as_utc(last_seen_at) if last_seen_at is not None else None
        spread = (
            max_price - min_price
            if max_price is not None and min_price is not None
            else None
        )
        return ProductListItem(
            id=product.id,
            slug=product.slug,
            category=product.category,
            brand=product.brand,
            model=product.model,
            name=product.name,
            name_ar=product.name_ar,
            image_url=product.image_url,
            lowest_price_egp=min_price,
            highest_price_egp=max_price,
            price_spread_egp=spread,
            merchant_count=count,
            last_verified_at=verified,
            is_stale=stale_price(verified),
            specs=product.specs or {},
        )

    async def list_products(
        self,
        db: AsyncSession,
        *,
        query: str | None = None,
        category: ProductCategory | None = None,
        brand: str | None = None,
        min_price: Decimal | None = None,
        max_price: Decimal | None = None,
        merchant_key: str | None = None,
        in_stock: bool | None = None,
        socket: str | None = None,
        ram_type: str | None = None,
        min_vram_gb: int | None = None,
        sort: SortOption = SortOption.PRICE_ASC,
        page: int = 1,
        page_size: int = 20,
    ) -> ProductPage:
        min_sq = self._min_price_subquery()
        stmt: Select = (
            select(
                Product,
                min_sq.c.min_price,
                min_sq.c.max_price,
                min_sq.c.offer_count,
                min_sq.c.last_seen_at,
            )
            .outerjoin(min_sq, min_sq.c.product_id == Product.id)
            .where(Product.is_active.is_(True))
        )
        backend = "database"
        meilisearch_ids: list[int] | None = None

        if query:
            meilisearch_ids = search_service.search_all(query)
            if meilisearch_ids is not None:
                backend = "meilisearch"
            else:
                like = f"%{query}%"
                stmt = stmt.where(
                    or_(
                        Product.name.ilike(like),
                        Product.name_ar.ilike(like),
                        Product.brand.ilike(like),
                        Product.model.ilike(like),
                        Product.slug.ilike(like),
                    )
                )
        if category:
            stmt = stmt.where(Product.category == category)
        if brand:
            stmt = stmt.where(Product.brand.ilike(brand))
        if min_price is not None:
            stmt = stmt.where(min_sq.c.min_price >= min_price)
        if max_price is not None:
            stmt = stmt.where(min_sq.c.min_price <= max_price)
        if merchant_key:
            stmt = stmt.where(
                Product.id.in_(
                    select(Offer.product_id)
                    .join(Merchant, Merchant.id == Offer.merchant_id)
                    .join(Product, Product.id == Offer.product_id)
                    .where(
                        Merchant.key == merchant_key,
                        or_(
                            Merchant.key != "2b",
                            Product.category == ProductCategory.LAPTOP,
                        ),
                    )
                )
            )
        if in_stock is False:
            stmt = stmt.where(or_(min_sq.c.offer_count.is_(None), min_sq.c.offer_count == 0))
        else:
            stmt = stmt.where(min_sq.c.offer_count > 0)
        if socket and socket.strip():
            wanted_socket = socket.strip()
            # Coolers list several supported sockets in a comma-separated field.
            stmt = stmt.where(
                or_(
                    func.upper(Product.specs["socket"].as_string())
                    == wanted_socket.upper(),
                    Product.specs["sockets"].as_string().ilike(f"%{wanted_socket}%"),
                )
            )
        if ram_type and ram_type.strip():
            wanted_ram = ram_type.strip().upper()
            stmt = stmt.where(
                or_(
                    func.upper(Product.specs["memory"].as_string()) == wanted_ram,
                    func.upper(Product.specs["ram_type"].as_string()) == wanted_ram,
                    func.upper(Product.specs["type"].as_string()) == wanted_ram,
                )
            )
        if min_vram_gb is not None:
            allowed_vram = [
                f"{size}GB" for size in VRAM_SIZES_GB if size >= min_vram_gb
            ]
            vram = func.replace(
                func.upper(Product.specs["vram"].as_string()), " ", ""
            )
            stmt = stmt.where(vram.in_(allowed_vram))

        if backend == "database":
            if sort == SortOption.PRICE_DESC:
                stmt = stmt.order_by(min_sq.c.min_price.desc().nullslast(), Product.id)
            elif sort == SortOption.RECENCY:
                stmt = stmt.order_by(Product.created_at.desc(), Product.id)
            elif sort == SortOption.NAME:
                stmt = stmt.order_by(Product.name.asc(), Product.id)
            elif sort == SortOption.POPULARITY:
                stmt = stmt.order_by(
                    min_sq.c.offer_count.desc().nullslast(),
                    min_sq.c.min_price.asc().nullslast(),
                    Product.id,
                )
            elif sort == SortOption.BEST_OFFER:
                stmt = stmt.order_by(
                    case((min_sq.c.last_seen_at >= freshness_cutoff(), 0), else_=1),
                    min_sq.c.min_price.asc().nullslast(),
                    min_sq.c.offer_count.desc().nullslast(),
                    Product.id,
                )
            else:
                stmt = stmt.order_by(min_sq.c.min_price.asc().nullslast(), Product.id)

        if meilisearch_ids is not None:
            offset = (page - 1) * page_size
            total = 0
            selected_rows = []
            for start in range(0, len(meilisearch_ids), 500):
                ids = meilisearch_ids[start : start + 500]
                ordered_stmt = stmt.where(Product.id.in_(ids)).order_by(
                    case({pid: idx for idx, pid in enumerate(ids)}, value=Product.id)
                )
                result = await db.execute(ordered_stmt)
                for row in result.all():
                    if offset <= total < offset + page_size:
                        selected_rows.append(row)
                    total += 1
            rows = selected_rows
        else:
            total = await db.scalar(
                select(func.count()).select_from(stmt.order_by(None).subquery())
            )
            result = await db.execute(
                stmt.offset((page - 1) * page_size).limit(page_size)
            )
            rows = result.all()

        items = [
            self._to_item(product, price, count or 0, last_seen, highest)
            for product, price, highest, count, last_seen in rows
        ]
        return ProductPage(
            items=items, total=int(total or 0), page=page, page_size=page_size,
            query=query, search_backend=backend,
        )

    async def get_detail(
        self, db: AsyncSession, *, product_id: int | None = None, slug: str | None = None
    ) -> ProductDetail | None:
        stmt = select(Product).where(Product.is_active.is_(True))
        if slug is not None:
            stmt = stmt.where(Product.slug == slug)
        elif product_id is not None:
            stmt = stmt.where(Product.id == product_id)
        else:
            return None

        stmt = stmt.options(joinedload(Product.offers).joinedload(Offer.merchant))
        result = await db.execute(stmt)
        product = result.unique().scalar_one_or_none()
        if product is None:
            return None

        offers = [
            offer
            for offer in product.offers
            if not (
                getattr(getattr(offer, "merchant", None), "key", None) == "2b"
                and product.category != ProductCategory.LAPTOP
            )
        ]
        best, ranked = rank_offers(offers, product_category=product.category)
        price_rows = await db.execute(
            select(PriceHistory)
            .where(PriceHistory.offer_id.in_([o.id for o in offers]))
            .order_by(PriceHistory.captured_at.desc())
            .limit(50)
        )
        history = list(price_rows.scalars().all())

        in_stock_prices = [o.price_egp for o in offers if o.in_stock]
        item = self._to_item(
            product,
            best.price_egp if best else None,
            len(in_stock_prices),
            latest_verification(offers),
            max(in_stock_prices) if in_stock_prices else None,
        )
        detail = ProductDetail.model_validate(item)
        detail.description = product.description
        detail.price_history = [
            PricePoint(
                price_egp=p.price_egp, in_stock=p.in_stock, captured_at=p.captured_at
            )
            for p in history
        ]
        if best:
            detail.best_offer = BestOffer(
                **OfferReadShape(best),
                reason=best_offer_reason(best),
                sponsored=False,
            )
        detail.offers = [OfferRead(**OfferReadShape(o)) for o in ranked]
        return detail

    async def get_price_history(
        self, db: AsyncSession, product_id: int, limit: int = 50
    ) -> list[PriceHistory]:
        result = await db.execute(
            select(PriceHistory)
            .join(Offer, Offer.id == PriceHistory.offer_id)
            .join(Merchant, Merchant.id == Offer.merchant_id)
            .join(Product, Product.id == Offer.product_id)
            .where(Offer.product_id == product_id)
            .where(
                or_(
                    Merchant.key != "2b",
                    Product.category == ProductCategory.LAPTOP,
                )
            )
            .order_by(PriceHistory.captured_at.desc())
            .limit(limit)
        )
        return list(result.scalars().all())

    async def create_product(self, db: AsyncSession, data: ProductCreate) -> Product:
        product = Product(**data.model_dump())
        db.add(product)
        await db.flush()
        await db.refresh(product)
        search_service.index_product(product)
        return product

    async def update_product(
        self, db: AsyncSession, product: Product, data: ProductUpdate
    ) -> Product:
        for field, value in data.model_dump(exclude_unset=True).items():
            setattr(product, field, value)
        await db.flush()
        await db.refresh(product)
        search_service.index_product(product)
        return product

    async def delete_product(self, db: AsyncSession, product: Product) -> None:
        search_service.delete_product(product.id)
        await db.delete(product)
        await db.flush()

    @staticmethod
    async def list_merchants(db: AsyncSession) -> list[Merchant]:
        result = await db.execute(select(Merchant).order_by(Merchant.name))
        return list(result.scalars().all())


def OfferReadShape(offer: Offer) -> dict:
    """Serialise an offer with its merchant (avoids circular schema imports)."""
    return {
        "id": offer.id,
        "url": offer.url,
        "price_egp": offer.price_egp,
        "in_stock": offer.in_stock,
        "last_seen_at": offer.last_seen_at,
        "merchant": {
            "id": offer.merchant.id,
            "key": offer.merchant.key,
            "name": offer.merchant.name,
            "name_ar": offer.merchant.name_ar,
            "base_url": offer.merchant.base_url,
            "is_active": offer.merchant.is_active,
        },
    }


catalog_service = CatalogService()
