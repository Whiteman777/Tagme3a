"""M1 catalog tests: seed, search, detail, best-offer ranking, filters, admin RBAC."""
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from httpx import AsyncClient
from sqlalchemy import select

from app.core.db import AsyncSession
from app.models.catalog import Merchant, Offer, Product, ProductCategory
from app.models.user import User, UserRole
from app.services.search import search_service


async def test_seed_and_list(client: AsyncClient, seeded: None) -> None:
    response = await client.get("/api/v1/products")
    assert response.status_code == 200
    body = response.json()
    assert body["total"] >= 15
    assert len(body["items"]) > 0
    assert body["items"][0]["lowest_price_egp"] is not None


async def test_search_arabic(client: AsyncClient, seeded: None) -> None:
    response = await client.get("/api/v1/products", params={"q": "جيجابايت"})
    assert response.status_code == 200
    assert response.json()["total"] >= 1


async def test_filter_by_category_and_merchant(client: AsyncClient, seeded: None) -> None:
    response = await client.get(
        "/api/v1/products", params={"category": "gpu", "merchant": "sigma"}
    )
    assert response.status_code == 200
    body = response.json()
    assert body["total"] >= 3
    assert all(item["category"] == "gpu" for item in body["items"])


async def test_detail_has_ranked_offers_and_history(client: AsyncClient, seeded: None) -> None:
    response = await client.get("/api/v1/products/rtx-4060-windforce")
    assert response.status_code == 200
    body = response.json()
    assert body["best_offer"] is not None
    assert body["best_offer"]["merchant"]["key"] == "sigma"
    assert body["best_offer"]["reason"] == "lowest_price_in_stock"
    prices = [o["price_egp"] for o in body["offers"] if o["in_stock"]]
    assert prices == sorted(prices)
    assert len(body["price_history"]) > 0


async def test_2b_component_offers_are_hidden_but_laptop_offers_remain(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    product = await db.scalar(select(Product).where(Product.slug == "rtx-4060-windforce"))
    merchant = await db.scalar(select(Merchant).where(Merchant.key == "2b"))
    assert product is not None and merchant is not None
    db.add(
        Offer(
            product_id=product.id,
            merchant_id=merchant.id,
            url="https://2b.com.eg/products/rtx-4060",
            price_egp=Decimal("17000"),
            in_stock=True,
            match_confidence=Decimal("0.99"),
            last_seen_at=datetime.now(UTC),
        )
    )
    await db.commit()

    detail = await client.get(f"/api/v1/products/{product.slug}")
    assert detail.status_code == 200
    assert all(offer["merchant"]["key"] != "2b" for offer in detail.json()["offers"])

    two_b_products = await client.get("/api/v1/products", params={"merchant": "2b"})
    assert two_b_products.status_code == 200
    assert two_b_products.json()["items"]
    assert all(
        item["category"] == ProductCategory.LAPTOP.value
        for item in two_b_products.json()["items"]
    )


async def test_price_history_endpoint(client: AsyncClient, seeded: None) -> None:
    response = await client.get("/api/v1/products/1/price-history")
    assert response.status_code == 200
    assert isinstance(response.json(), list)


async def test_spec_facet_filters(client: AsyncClient, seeded: None) -> None:
    am5 = await client.get("/api/v1/products", params={"socket": "AM5"})
    assert am5.status_code == 200
    am5_slugs = {item["slug"] for item in am5.json()["items"]}
    assert {"ryzen-5-7600", "ryzen-7-7800x3d", "b650m-k"} <= am5_slugs
    assert "intel-i5-14600kf" not in am5_slugs
    # Coolers list every supported socket, so a socket facet finds them too.
    assert "cooler-peerless-assassin-120-se" in am5_slugs

    ddr5 = await client.get("/api/v1/products", params={"ram_type": "DDR5"})
    assert ddr5.status_code == 200
    ddr5_slugs = {item["slug"] for item in ddr5.json()["items"]}
    assert {"ddr5-8g-5600", "ddr5-16g-6000", "ddr5-32g-6000", "b650m-k"} <= ddr5_slugs
    assert "psu-750w-gold" not in ddr5_slugs

    vram = await client.get("/api/v1/products", params={"min_vram_gb": 12})
    assert vram.status_code == 200
    assert {item["slug"] for item in vram.json()["items"]} == {
        "rtx-4070-super",
        "rx-7800-xt",
    }


async def test_in_stock_filter(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    product = await db.scalar(
        select(Product).where(Product.slug == "rtx-4060-windforce")
    )
    assert product is not None
    offers = list(
        (await db.scalars(select(Offer).where(Offer.product_id == product.id))).all()
    )
    for offer in offers:
        offer.in_stock = False
    await db.commit()

    unavailable = await client.get("/api/v1/products", params={"in_stock": "false"})
    assert unavailable.status_code == 200
    assert unavailable.json()["total"] == 1
    item = unavailable.json()["items"][0]
    assert item["slug"] == "rtx-4060-windforce"
    assert item["merchant_count"] == 0
    assert item["lowest_price_egp"] is None
    assert item["price_spread_egp"] is None

    available = await client.get("/api/v1/products", params={"in_stock": "true"})
    assert available.status_code == 200
    assert available.json()["total"] == 18
    assert "rtx-4060-windforce" not in {
        row["slug"] for row in available.json()["items"]
    }
    default = await client.get("/api/v1/products")
    assert default.status_code == 200
    assert "rtx-4060-windforce" not in {
        row["slug"] for row in default.json()["items"]
    }


async def test_meilisearch_paginates_after_current_offer_filtering(
    client: AsyncClient,
    db: AsyncSession,
    seeded: None,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    stale = await db.scalar(select(Product).where(Product.slug == "rtx-4060-windforce"))
    first = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    second = await db.scalar(select(Product).where(Product.slug == "ryzen-7-7800x3d"))
    assert stale is not None and first is not None and second is not None
    offers = list(
        (await db.scalars(select(Offer).where(Offer.product_id == stale.id))).all()
    )
    for offer in offers:
        offer.last_seen_at = datetime.now(UTC) - timedelta(days=10)
    await db.commit()

    def fake_search(
        query: str,
        *,
        category: str | None = None,
        brand: str | None = None,
        limit: int = 20,
        offset: int = 0,
    ) -> tuple[list[int], int]:
        assert query == "component"
        assert limit == 500 and offset == 0
        return [stale.id, first.id, second.id], 3

    monkeypatch.setattr(search_service, "search", fake_search)
    response = await client.get(
        "/api/v1/products",
        params={"q": "component", "page": 2, "page_size": 1},
    )

    assert response.status_code == 200
    body = response.json()
    assert body["search_backend"] == "meilisearch"
    assert body["total"] == 2
    assert [item["slug"] for item in body["items"]] == [second.slug]


async def test_price_spread_fields(client: AsyncClient, seeded: None) -> None:
    response = await client.get(
        "/api/v1/products", params={"category": "gpu", "page_size": 10}
    )
    assert response.status_code == 200
    items = response.json()["items"]
    assert len(items) == 3
    for item in items:
        lowest = Decimal(str(item["lowest_price_egp"]))
        highest = Decimal(str(item["highest_price_egp"]))
        spread = Decimal(str(item["price_spread_egp"]))
        assert highest > lowest
        assert spread == highest - lowest
        assert item["merchant_count"] == 3


async def test_popularity_and_best_offer_sorts(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    target = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    assert target is not None
    offers = list(
        (
            await db.scalars(
                select(Offer).where(Offer.product_id == target.id).order_by(Offer.id)
            )
        ).all()
    )
    offers[0].last_seen_at = datetime.now(UTC) - timedelta(days=10)
    for offer in offers[1:]:
        offer.in_stock = False
    await db.commit()

    popular = await client.get(
        "/api/v1/products", params={"sort": "popularity", "page_size": 50}
    )
    assert popular.status_code == 200
    counts = [item["merchant_count"] for item in popular.json()["items"]]
    assert counts == sorted(counts, reverse=True)
    assert target.id not in {item["id"] for item in popular.json()["items"]}

    best = await client.get(
        "/api/v1/products", params={"sort": "best_offer", "page_size": 50}
    )
    assert best.status_code == 200
    assert best.json()["items"][0]["id"] != target.id
    assert target.id not in {item["id"] for item in best.json()["items"]}


async def test_admin_requires_admin_role(client: AsyncClient, db: AsyncSession) -> None:
    response = await client.post(
        "/api/v1/admin/products",
        json={
            "slug": "test-part", "category": "cpu", "brand": "Test", "model": "X1",
            "name": "Test Part",
        },
    )
    assert response.status_code == 403


async def test_admin_can_create_and_delete(
    client: AsyncClient, db: AsyncSession, auth_uid: str
) -> None:
    user = await db.scalar(select(User).where(User.firebase_uid == auth_uid))
    if user is None:
        user = User(firebase_uid=auth_uid, email="admin@example.com", role=UserRole.ADMIN)
        db.add(user)
    else:
        user.role = UserRole.ADMIN
    await db.commit()

    created = await client.post(
        "/api/v1/admin/products",
        json={
            "slug": "test-part", "category": "cpu", "brand": "Test", "model": "X1",
            "name": "Test Part",
        },
    )
    assert created.status_code == 201, created.text
    product_id = created.json()["id"]

    deleted = await client.delete(f"/api/v1/admin/products/{product_id}")
    assert deleted.status_code == 204
