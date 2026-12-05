"""M5 laptop recommender: deterministic scoring, budget gates and API parity."""

from dataclasses import dataclass
from datetime import UTC, datetime
from decimal import Decimal

from httpx import AsyncClient
from sqlalchemy import select, update

from app.core.db import AsyncSession
from app.models.catalog import Offer, Product, ProductCategory
from app.schemas.laptop import LaptopUseCase
from app.services.recommender import (
    LaptopCandidate,
    budget_tier,
    recommend_laptops_from_candidates,
    score_laptop,
)


@dataclass
class FakeLaptop:
    id: int
    slug: str
    category: ProductCategory
    brand: str
    model: str
    name: str
    name_ar: str | None
    image_url: str | None
    specs: dict


def _laptop(product_id: int, price: str, **specs) -> LaptopCandidate:
    product = FakeLaptop(
        id=product_id,
        slug=f"laptop-{product_id}",
        category=ProductCategory.LAPTOP,
        brand="Test",
        model=f"Model {product_id}",
        name=f"Test Laptop {product_id}",
        name_ar=None,
        image_url=None,
        specs=specs,
    )
    return LaptopCandidate(product=product, price_egp=Decimal(price))


def _gpu_first() -> LaptopCandidate:
    return _laptop(
        1,
        "50000",
        cpu="Ryzen 5 7530U",
        gpu="RTX 4070",
        ram_gb=16,
        storage_gb=512,
        screen="15.6 FHD 165Hz",
        weight_kg=2.5,
        battery_wh=60,
    )


def _cpu_first() -> LaptopCandidate:
    return _laptop(
        2,
        "50000",
        cpu="Ryzen 9 8945HX",
        gpu="Radeon Graphics",
        ram_gb=32,
        storage_gb=1024,
        screen="16 QHD 120Hz",
        weight_kg=2.0,
        battery_wh=80,
    )


def test_gaming_prefers_graphics_and_engineering_prefers_processor() -> None:
    candidates = [_cpu_first(), _gpu_first()]

    gaming = recommend_laptops_from_candidates(
        candidates,
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("60000"),
        limit=2,
    )
    assert [rec.product_id for rec in gaming.recommendations] == [1, 2]
    assert gaming.recommendations[0].score > gaming.recommendations[1].score

    engineering = recommend_laptops_from_candidates(
        candidates,
        use_case=LaptopUseCase.ENGINEERING,
        budget_egp=Decimal("60000"),
        limit=2,
    )
    assert [rec.product_id for rec in engineering.recommendations] == [2, 1]


def test_budget_filter_and_tiers() -> None:
    candidates = [
        _laptop(
            1,
            "20000",
            cpu="Ryzen 5 7530U",
            gpu="Radeon Graphics",
            ram_gb=8,
            storage_gb=512,
            screen="15.6 FHD 60Hz",
            weight_kg=1.6,
            battery_wh=47,
        ),
        _laptop(
            2,
            "30000",
            cpu="Ryzen 7 7435HS",
            gpu="RTX 4050",
            ram_gb=16,
            storage_gb=512,
            screen="15.6 FHD 144Hz",
            weight_kg=2.3,
            battery_wh=90,
        ),
    ]

    result = recommend_laptops_from_candidates(
        candidates,
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("25000"),
        limit=5,
    )
    assert result.total_candidates == 1
    assert [rec.product_id for rec in result.recommendations] == [1]
    assert budget_tier(Decimal("25000")).value == "entry"
    assert budget_tier(Decimal("25001")).value == "mid"
    assert budget_tier(Decimal("50001")).value == "premium"
    assert budget_tier(Decimal("85001")).value == "enthusiast"


def test_near_budget_fallback_only_runs_when_nothing_eligible_fits() -> None:
    close = _gpu_first()
    over_budget = recommend_laptops_from_candidates(
        [close],
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("45000"),
    )
    assert [item.product_id for item in over_budget.recommendations] == [close.product.id]
    assert over_budget.recommendations[0].price_egp == Decimal("50000")
    assert any(
        "exceeds it by EGP 5,000" in reason for reason in over_budget.recommendations[0].reasons
    )

    outside_near_budget_limit = recommend_laptops_from_candidates(
        [close],
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("40000"),
    )
    assert outside_near_budget_limit.recommendations == ()

    in_budget = _laptop(
        3,
        "30000",
        cpu="Ryzen 5 7530U",
        gpu="Radeon Graphics",
        ram_gb=8,
        storage_gb=512,
        screen="15.6 FHD 60Hz",
        weight_kg=1.6,
        battery_wh=47,
    )
    preferred = recommend_laptops_from_candidates(
        [in_budget, close],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("45000"),
        limit=5,
    )
    assert [item.product_id for item in preferred.recommendations] == [3]


def test_sparse_specs_are_excluded_and_partial_specs_warn() -> None:
    blank = _laptop(1, "20000")
    assert score_laptop(blank.product, LaptopUseCase.GAMING).coverage == 0.0

    result = recommend_laptops_from_candidates(
        [blank],
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("30000"),
    )
    assert result.total_candidates == 1
    assert result.insufficient_data == 1
    assert result.recommendations == ()

    partial = _laptop(2, "30000", gpu="RTX 4050", ram_gb=16)
    profile = score_laptop(partial.product, LaptopUseCase.GAMING)
    assert profile.coverage == 0.5
    assert any("Processor" in warning for warning in profile.warnings)
    assert any("Display" in warning for warning in profile.warnings)
    assert any("Spec coverage is 50%" in warning for warning in profile.warnings)

    ranked = recommend_laptops_from_candidates(
        [partial],
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("30000"),
    )
    assert ranked.recommendations[0].spec_coverage == 0.5
    assert ranked.recommendations[0].warnings
    assert ranked.recommendations[0].reasons


def test_scoring_is_deterministic_and_explained() -> None:
    candidate = _gpu_first()
    first = score_laptop(candidate.product, LaptopUseCase.GAMING)
    second = score_laptop(candidate.product, LaptopUseCase.GAMING)
    assert first == second
    assert first.score > 0
    assert first.coverage == 1.0
    assert sum(dimension.weight for dimension in first.breakdown) == 1.0
    assert any("RTX 4070" in reason for reason in first.reasons)

    result = recommend_laptops_from_candidates(
        [candidate],
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("60000"),
    )
    rec = result.recommendations[0]
    assert rec.merchant_key is None
    assert any("EGP 60,000 budget" in reason for reason in rec.reasons)
    assert {dimension.key for dimension in rec.breakdown} == {
        "cpu",
        "gpu",
        "ram",
        "storage",
        "display",
        "portability",
        "battery",
    }


async def _laptop_id(db: AsyncSession, slug: str) -> int:
    product = await db.scalar(select(Product).where(Product.slug == slug))
    assert product is not None
    return product.id


async def test_recommend_api_ranks_seeded_laptops(client: AsyncClient, seeded: None) -> None:
    response = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "gaming", "budget": "60000", "limit": 5},
    )
    assert response.status_code == 200, response.text
    body = response.json()

    assert body["use_case"] == "gaming"
    assert body["budget_tier"] == "premium"
    assert body["scoring_version"] == "laptop-scoring-1"
    assert body["total_candidates"] == 3
    assert body["insufficient_data"] == 0
    assert body["unpriced_candidates"] == 0

    names = [item["name"] for item in body["recommendations"]]
    assert names == [
        "Lenovo Legion 5 (Ryzen 7 / RTX 4060)",
        "ASUS TUF Gaming A15 (Ryzen 7 / RTX 4050)",
        "Lenovo IdeaPad Slim 3 (Ryzen 5 / 8GB)",
    ]
    scores = [item["score"] for item in body["recommendations"]]
    assert scores == sorted(scores, reverse=True)
    for item in body["recommendations"]:
        assert Decimal(item["price_egp"]) <= Decimal("60000")
        assert item["reasons"]
        assert item["breakdown"]
        assert item["merchant_key"] == "sigma"

    wider = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "gaming", "budget": "100000", "limit": 5},
    )
    assert wider.status_code == 200
    assert wider.json()["total_candidates"] == 4
    assert wider.json()["recommendations"][0]["slug"] == "laptop-zephyrus-g16"


async def test_recommend_api_returns_bounded_near_budget_laptop(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    product_id = await _laptop_id(db, "laptop-zephyrus-g16")
    laptop_ids = list(
        await db.scalars(select(Product.id).where(Product.category == ProductCategory.LAPTOP))
    )
    await db.execute(update(Offer).where(Offer.product_id.in_(laptop_ids)).values(in_stock=False))
    await db.execute(
        update(Offer)
        .where(Offer.product_id == product_id)
        .values(
            price_egp=Decimal("110000"),
            in_stock=True,
            last_seen_at=datetime.now(UTC),
        )
    )
    await db.commit()

    response = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "gaming", "budget": "100000", "limit": 3},
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert [item["slug"] for item in body["recommendations"]] == ["laptop-zephyrus-g16"]
    assert Decimal(body["recommendations"][0]["price_egp"]) == Decimal("110000")
    assert any(
        "exceeds it by EGP 10,000" in reason
        for reason in body["recommendations"][0]["reasons"]
    )


async def test_recommend_api_rejects_bad_queries(client: AsyncClient, seeded: None) -> None:
    bad_use_case = await client.get(
        "/api/v1/laptops/recommend", params={"use_case": "mining", "budget": "50000"}
    )
    assert bad_use_case.status_code == 422

    missing_budget = await client.get("/api/v1/laptops/recommend", params={"use_case": "gaming"})
    assert missing_budget.status_code == 422

    zero_budget = await client.get(
        "/api/v1/laptops/recommend", params={"use_case": "gaming", "budget": "0"}
    )
    assert zero_budget.status_code == 422


async def test_recommend_api_skips_laptops_without_eligible_offers(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    tuf_id = await _laptop_id(db, "laptop-tuf-a15")
    await db.execute(update(Offer).where(Offer.product_id == tuf_id).values(in_stock=False))
    await db.commit()

    response = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "gaming", "budget": "60000"},
    )
    assert response.status_code == 200, response.text
    body = response.json()

    assert body["unpriced_candidates"] == 1
    assert body["total_candidates"] == 2
    assert "laptop-tuf-a15" not in {item["slug"] for item in body["recommendations"]}
