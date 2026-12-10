"""Budget/spec regression cases for PC and laptop recommendations."""

from dataclasses import dataclass
from decimal import Decimal

import pytest

from app.models.catalog import ProductCategory
from app.schemas.builder import BuildUseCase
from app.schemas.laptop import LaptopUseCase
from app.services.builder import PricedComponent, optimize_from_components
from app.services.recommender import LaptopCandidate, recommend_laptops_from_candidates


@dataclass
class FakeProduct:
    id: int
    category: ProductCategory
    brand: str
    model: str
    name: str
    specs: dict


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


def _priced(
    product_id: int,
    category: ProductCategory,
    brand: str,
    model: str,
    specs: dict,
    price: str,
) -> PricedComponent:
    product = FakeProduct(
        id=product_id,
        category=category,
        brand=brand,
        model=model,
        name=f"{brand} {model}",
        specs=specs,
    )
    return PricedComponent(product=product, price_egp=Decimal(price))


@pytest.mark.parametrize(
    (
        "cpu_specs",
        "gpu_specs",
        "psu_spec_key",
        "undersized_psu_w",
        "adequate_psu_w",
        "expected_load_w",
    ),
    [
        ({"tdp": 65}, {"tdp": 180}, "wattage", 500, 550, 393),
        (
            {"tdp": 65},
            {"tdp_reference_w": 220, "minimum_psu_w": 550},
            "wattage",
            550,
            600,
            433,
        ),
        ({"tdp": 65}, {"tdp": 350, "minimum_psu_w": 750}, "wattage", 700, 750, 563),
        ({"power_draw_w": 65}, {"power_draw_w": 180}, "power_w", 500, 550, 393),
        ({"power_draw_w": 65}, {"power_draw_w": 180}, "watts", 500, 550, 393),
    ],
)
@pytest.mark.parametrize(
    ("budget", "should_recommend"),
    [
        ("52500", True),
        ("43750", True),
        ("43749.99", False),
    ],
)
def test_pc_builds_never_select_an_undersized_psu_at_budget_edges(
    cpu_specs: dict,
    gpu_specs: dict,
    psu_spec_key: str,
    undersized_psu_w: int,
    adequate_psu_w: int,
    expected_load_w: int,
    budget: str,
    should_recommend: bool,
) -> None:
    components = [
        _priced(
            1,
            ProductCategory.CPU,
            "AMD",
            "Ryzen 5 7600",
            {"socket": "AM5", "memory": "DDR5", **cpu_specs},
            "10000",
        ),
        _priced(
            2,
            ProductCategory.MOTHERBOARD,
            "ASUS",
            "B650 ATX",
            {
                "socket": "AM5",
                "memory": "DDR5",
                "form_factor": "ATX",
                "m2_slots": 2,
            },
            "8000",
        ),
        _priced(
            3,
            ProductCategory.RAM,
            "Corsair",
            "16GB DDR5",
            {"type": "DDR5", "capacity_gb": 16},
            "3000",
        ),
        _priced(
            4,
            ProductCategory.GPU,
            "NVIDIA",
            "RTX 4060",
            {"vram": "8GB", "length_mm": 250, **gpu_specs},
            "20000",
        ),
        _priced(
            5,
            ProductCategory.STORAGE,
            "WD",
            "512GB NVMe",
            {"interface": "NVMe", "capacity_gb": 512},
            "2500",
        ),
        _priced(
            6,
            ProductCategory.CASE,
            "NZXT",
            "ATX case",
            {
                "supported_form_factors": ["ATX"],
                "max_gpu_mm": 350,
                "max_cooler_mm": 170,
            },
            "3000",
        ),
        _priced(
            7,
            ProductCategory.COOLER,
            "Thermalright",
            "PA120",
            {"sockets": "AM4,AM5", "height_mm": 157, "tdp_rating": 250},
            "1000",
        ),
        _priced(
            8,
            ProductCategory.PSU,
            "Test",
            f"{undersized_psu_w}W PSU",
            {psu_spec_key: undersized_psu_w},
            "2500",
        ),
        _priced(
            9,
            ProductCategory.PSU,
            "Test",
            f"{adequate_psu_w}W PSU",
            {psu_spec_key: adequate_psu_w},
            "5000",
        ),
    ]

    results = optimize_from_components(
        components,
        budget_egp=Decimal(budget),
        use_case=BuildUseCase.GAMING,
    )

    if not should_recommend:
        assert results == []
        return

    assert results
    for result in results:
        psu = next(
            item for item in result.components if item.product.category == ProductCategory.PSU
        )
        assert psu.product.specs[psu_spec_key] == adequate_psu_w
        assert result.compatible
        assert result.compatibility.estimated_load_w == expected_load_w
        assert result.compatibility.recommended_psu_w == adequate_psu_w
        assert all(issue.code != "PSU_UNDERSIZED" for issue in result.compatibility.issues)


@pytest.mark.parametrize(
    ("budget", "should_recommend"),
    [
        ("50000", True),
        ("41666.67", True),
        ("41666.66", False),
    ],
)
@pytest.mark.parametrize("use_case", list(LaptopUseCase))
def test_laptop_recommendations_respect_the_exact_near_budget_limit(
    budget: str,
    should_recommend: bool,
    use_case: LaptopUseCase,
) -> None:
    candidate = LaptopCandidate(
        product=FakeLaptop(
            id=90,
            slug="gaming-laptop",
            category=ProductCategory.LAPTOP,
            brand="Test",
            model="Gaming 4070",
            name="Test Gaming Laptop",
            name_ar=None,
            image_url=None,
            specs={
                "cpu": "Ryzen 7 8845HS",
                "gpu": "RTX 4070",
                "ram_gb": 16,
                "storage_gb": 512,
                "screen": "15.6 FHD 165Hz",
                "weight_kg": 2.2,
                "battery_wh": 70,
            },
        ),
        price_egp=Decimal("50000"),
    )

    result = recommend_laptops_from_candidates(
        [candidate],
        use_case=use_case,
        budget_egp=Decimal(budget),
    )

    assert bool(result.recommendations) is should_recommend
    if should_recommend:
        assert result.recommendations[0].product_id == candidate.product.id
        assert result.recommendations[0].price_egp == candidate.price_egp
