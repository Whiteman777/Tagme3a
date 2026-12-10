"""M5 laptop recommender: deterministic scoring, budget gates and API parity."""

from dataclasses import dataclass
from datetime import UTC, datetime
from decimal import Decimal
from types import SimpleNamespace

import pytest
from httpx import AsyncClient
from sqlalchemy import select, update

from app.core.db import AsyncSession
from app.models.catalog import Offer, Product, ProductCategory
from app.schemas.builder import BuildGpuPreference
from app.schemas.laptop import LaptopPriority, LaptopScreenSize, LaptopUseCase
from app.services.pricing import rank_offers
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


def test_gaming_requires_discrete_graphics_and_engineering_prefers_processor() -> None:
    candidates = [_cpu_first(), _gpu_first()]

    gaming = recommend_laptops_from_candidates(
        candidates,
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("60000"),
        limit=2,
    )
    assert [rec.product_id for rec in gaming.recommendations] == [1]
    assert gaming.insufficient_data == 1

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
    assert result.total_candidates == 2
    assert [rec.product_id for rec in result.recommendations] == [1, 2]
    assert budget_tier(Decimal("25000")).value == "entry"
    assert budget_tier(Decimal("25001")).value == "mid"
    assert budget_tier(Decimal("50001")).value == "premium"
    assert budget_tier(Decimal("85001")).value == "enthusiast"


def test_optional_laptop_preferences_are_strict_and_affect_ranking() -> None:
    selected = _laptop(
        31,
        "40000",
        cpu="Ryzen 7 8845HS",
        gpu="Radeon 780M",
        ram_gb=16,
        storage_gb=1024,
        screen="14 FHD 120Hz",
        weight_kg=1.4,
        battery_wh=75,
        local_warranty=True,
        shipping_available=True,
    )
    selected = LaptopCandidate(
        product=selected.product,
        price_egp=selected.price_egp,
        merchant_key="sigma",
        offer_url="https://sigma.example/laptop",
    )
    rejected = _laptop(
        32,
        "30000",
        cpu="Ryzen 5 7530U",
        gpu="RTX 4050",
        ram_gb=8,
        storage_gb=512,
        screen="15.6 FHD 60Hz",
        weight_kg=2.2,
        battery_wh=45,
    )

    result = recommend_laptops_from_candidates(
        [selected, rejected],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("50000"),
        priority=LaptopPriority.PORTABILITY,
        ram_gb=16,
        storage_gb=1024,
        gpu_preference=BuildGpuPreference.INTEGRATED,
        screen_size=LaptopScreenSize.THIRTEEN_TO_FOURTEEN,
        brand="Test",
        local_warranty=True,
        pickup_or_shipping=True,
    )

    assert [item.product_id for item in result.recommendations] == [31]

    storage_512 = recommend_laptops_from_candidates(
        [selected, rejected],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("50000"),
        storage_gb=512,
    )
    assert [item.product_id for item in storage_512.recommendations] == [32]

    storage_1024 = recommend_laptops_from_candidates(
        [selected, rejected],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("50000"),
        storage_gb=1024,
    )
    assert [item.product_id for item in storage_1024.recommendations] == [31]

    exact_8gb = recommend_laptops_from_candidates(
        [selected, rejected],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("50000"),
        ram_gb=8,
    )
    assert [item.product_id for item in exact_8gb.recommendations] == [32]

    too_much_ram = recommend_laptops_from_candidates(
        [selected, rejected],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("50000"),
        ram_gb=64,
    )
    assert too_much_ram.recommendations == ()

    wrong_brand = recommend_laptops_from_candidates(
        [selected],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("50000"),
        brand="Other",
    )
    assert wrong_brand.recommendations == ()


def test_laptop_priority_requires_and_uses_measured_signals() -> None:
    light = _laptop(
        71,
        "30000",
        cpu="Ryzen 7 8845HS",
        gpu="Radeon 780M",
        ram_gb=16,
        storage_gb=512,
        screen="14 FHD 120Hz",
        weight_kg=1.4,
        battery_wh=48,
    )
    heavy = _laptop(
        72,
        "30000",
        cpu="Ryzen 7 8845HS",
        gpu="Radeon 780M",
        ram_gb=16,
        storage_gb=512,
        screen="14 FHD 120Hz",
        weight_kg=2.8,
        battery_wh=100,
    )
    missing_weight = _laptop(
        73,
        "30000",
        cpu="Ryzen 7 8845HS",
        gpu="Radeon 780M",
        ram_gb=16,
        storage_gb=512,
        screen="14 FHD 120Hz",
        battery_wh=100,
    )
    invalid_weight = _laptop(
        76,
        "30000",
        cpu="Ryzen 7 8845HS",
        gpu="Radeon 780M",
        ram_gb=16,
        storage_gb=512,
        screen="14 FHD 120Hz",
        weight_kg=78.51,
        battery_wh=100,
    )
    missing_battery = _laptop(
        74,
        "30000",
        cpu="Ryzen 7 8845HS",
        gpu="Radeon 780M",
        ram_gb=16,
        storage_gb=512,
        screen="14 FHD 120Hz",
        weight_kg=1.3,
    )

    portability = recommend_laptops_from_candidates(
        [heavy, missing_weight, invalid_weight, light],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("40000"),
        priority=LaptopPriority.PORTABILITY,
    )
    assert [item.product_id for item in portability.recommendations] == [71, 72]
    assert portability.insufficient_data == 2

    battery = recommend_laptops_from_candidates(
        [light, missing_battery, heavy],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("40000"),
        priority=LaptopPriority.BATTERY_LIFE,
    )
    assert [item.product_id for item in battery.recommendations] == [72, 71]
    assert battery.insufficient_data == 1

    no_gpu_signal = _laptop(
        77,
        "30000",
        cpu="Ryzen 7 8845HS",
        ram_gb=16,
        storage_gb=512,
        screen="14 FHD 120Hz",
        weight_kg=1.5,
        battery_wh=75,
    )
    maximum_performance = recommend_laptops_from_candidates(
        [light, no_gpu_signal],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("40000"),
        priority=LaptopPriority.MAXIMUM_PERFORMANCE,
    )
    assert [item.product_id for item in maximum_performance.recommendations] == [71]
    assert maximum_performance.insufficient_data == 1


def test_screen_preference_does_not_read_cpu_model_as_screen_size() -> None:
    laptop = _laptop(
        75,
        "30000",
        cpu="Intel Core i5-13420H",
        gpu="Intel UHD Graphics",
        ram_gb=16,
        storage_gb=512,
        screen="FHD",
        weight_kg=1.8,
        battery_wh=60,
    )
    laptop.product.name = "Laptop Core i5-13420H"

    result = recommend_laptops_from_candidates(
        [laptop],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("40000"),
        screen_size=LaptopScreenSize.THIRTEEN_TO_FOURTEEN,
    )
    assert result.recommendations == ()


def test_near_budget_option_is_shown_with_in_budget_picks() -> None:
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
        [
            in_budget,
            _laptop(
                4,
                "35000",
                cpu="Ryzen 5 7530U",
                gpu="Radeon Graphics",
                ram_gb=8,
                storage_gb=512,
                screen="15.6 FHD 60Hz",
                weight_kg=1.6,
                battery_wh=47,
            ),
            _laptop(
                5,
                "40000",
                cpu="Ryzen 5 7530U",
                gpu="Radeon Graphics",
                ram_gb=8,
                storage_gb=512,
                screen="15.6 FHD 60Hz",
                weight_kg=1.6,
                battery_wh=47,
            ),
            close,
        ],
        use_case=LaptopUseCase.STUDENT,
        budget_egp=Decimal("45000"),
        limit=3,
    )
    assert len(preferred.recommendations) == 4
    preferred_ids = [item.product_id for item in preferred.recommendations]
    assert preferred_ids[0] in {3, 4, 5}
    assert preferred_ids[1] == close.product.id
    assert set(preferred_ids[2:]) == {3, 4, 5} - {preferred_ids[0]}
    assert (
        "A close alternative exceeds your requested budget by EGP 5,000."
        in preferred.recommendations[1].reasons
    )
    assert preferred.recommendations[0].score >= max(
        item.score for item in preferred.recommendations[2:]
    )
    assert preferred.lower_budget_egp == Decimal("40000")
    assert preferred.upper_budget_egp == Decimal("50000")
    assert preferred.minimum_budget_egp == Decimal("30000")

    no_nearby = recommend_laptops_from_candidates(
        [close],
        use_case=LaptopUseCase.GAMING,
        budget_egp=Decimal("40000"),
    )
    assert no_nearby.recommendations == ()
    assert no_nearby.upper_budget_egp == Decimal("50000")
    assert no_nearby.minimum_budget_egp == Decimal("50000")


def test_2b_offer_is_eligible_only_for_laptops() -> None:
    now = datetime.now(UTC)

    def offer(category: ProductCategory) -> SimpleNamespace:
        return SimpleNamespace(
            id=1,
            price_egp=Decimal("1000"),
            in_stock=True,
            url="https://2b.com.eg/product",
            match_confidence=Decimal("1"),
            last_seen_at=now,
            merchant=SimpleNamespace(key="2b"),
            product=SimpleNamespace(category=category),
        )

    component_offer = offer(ProductCategory.RAM)
    laptop_offer = offer(ProductCategory.LAPTOP)

    assert rank_offers([component_offer])[0] is None
    assert rank_offers([laptop_offer])[0] is laptop_offer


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


@pytest.mark.parametrize("use_case", list(LaptopUseCase))
@pytest.mark.parametrize("priority", list(LaptopPriority))
def test_fit_score_and_coverage_match_the_scored_dimensions(
    use_case: LaptopUseCase,
    priority: LaptopPriority,
) -> None:
    candidate = _laptop(
        9,
        "60000",
        cpu="Intel Core i7-14700HX",
        gpu="RTX 4070",
        ram_gb=32,
        storage_gb=1024,
        screen="16 QHD 165Hz",
        weight_kg=1.8,
        battery_wh=80,
    )

    profile = score_laptop(candidate.product, use_case, priority)
    total_weight = sum(dimension.weight for dimension in profile.breakdown)
    observed_weight = sum(
        dimension.weight for dimension in profile.breakdown if dimension.normalized is not None
    )
    expected_score = sum(dimension.contribution or 0.0 for dimension in profile.breakdown)

    assert profile.coverage == pytest.approx(observed_weight / total_weight, abs=0.0001)
    assert profile.score == pytest.approx(expected_score, abs=0.01)
    assert 0.0 <= profile.coverage <= 1.0
    assert 0.0 <= profile.score <= 100.0
    assert sum(dimension.effective_weight for dimension in profile.breakdown) == pytest.approx(
        1.0, abs=0.001
    )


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
    assert body["insufficient_data"] == 1
    assert body["unpriced_candidates"] == 0
    assert Decimal(body["lower_budget_egp"]) == Decimal("48900")
    assert Decimal(body["upper_budget_egp"]) == Decimal("89900")
    assert Decimal(body["minimum_budget_egp"]) == Decimal("37900")

    names = [item["name"] for item in body["recommendations"]]
    assert names == [
        "Lenovo Legion 5 (Ryzen 7 / RTX 4060)",
        "ASUS TUF Gaming A15 (Ryzen 7 / RTX 4050)",
    ]
    scores = [item["score"] for item in body["recommendations"]]
    assert scores == sorted(scores, reverse=True)
    assert "top-ranked result" in body["recommendations"][0]["explanation"]
    for item in body["recommendations"]:
        assert Decimal(item["price_egp"]) <= Decimal("60000")
        assert item["reasons"]
        assert item["breakdown"]
        assert item["merchant_key"] == "sigma"
        assert item["explanation"]
        assert "strongest recorded score drivers" in item["explanation"]
        assert item["explanation_source"] == "deterministic"
        assert item["sources"] == [
            {
                "id": f"product:{item['product_id']}",
                "label": str(item["product_id"]),
                "url": item["offer_url"],
            }
        ]

    wider = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "gaming", "budget": "100000", "limit": 5},
    )
    assert wider.status_code == 200
    assert wider.json()["total_candidates"] == 4
    assert wider.json()["recommendations"][0]["slug"] == "laptop-zephyrus-g16"


@pytest.mark.parametrize("use_case", list(LaptopUseCase))
@pytest.mark.parametrize("priority", list(LaptopPriority))
async def test_laptop_api_ranking_and_score_invariants_for_all_modes(
    client: AsyncClient,
    seeded: None,
    use_case: LaptopUseCase,
    priority: LaptopPriority,
) -> None:
    response = await client.get(
        "/api/v1/laptops/recommend",
        params={
            "use_case": use_case.value,
            "priority": priority.value,
            "budget": "100000",
            "limit": 3,
        },
    )
    assert response.status_code == 200, response.text
    rows = response.json()["recommendations"]
    assert len({row["product_id"] for row in rows}) == len(rows)

    for row in rows:
        assert 0 <= row["score"] <= 100
        assert 0.4 <= row["spec_coverage"] <= 1
        assert row["breakdown"]
        assert sum(
            dimension["contribution"] or 0 for dimension in row["breakdown"]
        ) == pytest.approx(row["score"], abs=0.05)

    in_budget = [row for row in rows if Decimal(row["price_egp"]) <= Decimal("100000")]
    near_budget = [row for row in rows if Decimal(row["price_egp"]) > Decimal("100000")]
    if in_budget:
        assert len(near_budget) <= 1
    else:
        assert len(near_budget) <= 3
    if near_budget and in_budget:
        assert rows.index(near_budget[0]) == 1
        assert Decimal(near_budget[0]["price_egp"]) <= Decimal("120000")

    order_values = [
        row["score"] / float(Decimal(row["price_egp"]))
        if priority == LaptopPriority.BEST_VALUE
        else row["score"]
        for row in in_budget
    ]
    assert order_values == sorted(order_values, reverse=True)


async def test_recommend_api_uses_a_suitable_laptop_near_a_35000_budget(
    client: AsyncClient, seeded: None
) -> None:
    response = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "gaming", "budget": "35000"},
    )
    assert response.status_code == 200, response.text
    body = response.json()

    assert [item["slug"] for item in body["recommendations"]] == ["laptop-tuf-a15"]
    assert Decimal(body["recommendations"][0]["price_egp"]) == Decimal("37900")
    assert Decimal(body["upper_budget_egp"]) == Decimal("37900")
    assert Decimal(body["minimum_budget_egp"]) == Decimal("37900")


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
        "exceeds it by EGP 10,000" in reason for reason in body["recommendations"][0]["reasons"]
    )
    assert Decimal(body["upper_budget_egp"]) == Decimal("110000")
    assert Decimal(body["minimum_budget_egp"]) == Decimal("110000")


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
