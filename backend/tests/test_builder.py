"""M4 PC builder tests: deterministic rules, validation, optimizer, saved builds."""

import math
from dataclasses import dataclass
from decimal import Decimal

import pytest
from httpx import AsyncClient
from sqlalchemy import select

from app.core.db import AsyncSession
from app.core.security import decode_token
from app.main import app
from app.models.catalog import Product, ProductCategory
from app.schemas.builder import BuildGpuPreference, BuildPriority, BuildUseCase
from app.services.builder import (
    PricedComponent,
    _performance,
    _prune,
    _score,
    _select_candidates,
    _upgradeability,
    optimize_from_components,
)
from app.services.compatibility import evaluate_build, has_partial_conflict


@dataclass
class FakePart:
    id: int
    category: ProductCategory
    brand: str
    model: str
    name: str
    specs: dict


def _parts() -> dict[str, FakePart]:
    return {
        "cpu": FakePart(
            1,
            ProductCategory.CPU,
            "AMD",
            "Ryzen 5 7600",
            "AMD Ryzen 5 7600",
            {"socket": "AM5", "tdp": 130, "memory": "DDR5"},
        ),
        "board": FakePart(
            2,
            ProductCategory.MOTHERBOARD,
            "Intel",
            "Z790",
            "Intel Z790",
            {
                "socket": "LGA1700",
                "memory": "DDR5",
                "form_factor": "ATX",
                "m2_slots": 0,
            },
        ),
        "ram": FakePart(
            3,
            ProductCategory.RAM,
            "Corsair",
            "DDR4",
            "Corsair DDR4",
            {"type": "DDR4", "capacity_gb": 16},
        ),
        "gpu": FakePart(
            4,
            ProductCategory.GPU,
            "Sapphire",
            "Long GPU",
            "Sapphire Long GPU",
            {"vram": "16GB", "length_mm": 350, "tdp": 300},
        ),
        "storage": FakePart(
            5,
            ProductCategory.STORAGE,
            "WD",
            "NVMe",
            "WD NVMe",
            {"interface": "NVMe", "capacity_gb": 1000},
        ),
        "case": FakePart(
            6,
            ProductCategory.CASE,
            "NZXT",
            "H5",
            "NZXT H5",
            {"form_factor": "MATX", "max_gpu_mm": 300, "max_cooler_mm": 150},
        ),
        "cooler": FakePart(
            7,
            ProductCategory.COOLER,
            "Thermalright",
            "Tall",
            "Thermalright Tall",
            {
                "sockets": "AM4,AM5",
                "height_mm": 170,
                "tdp_rating": 100,
            },
        ),
        "psu": FakePart(
            8,
            ProductCategory.PSU,
            "Seasonic",
            "300W",
            "Seasonic 300W",
            {"wattage": 300},
        ),
    }


def test_optimizer_returns_only_bounded_near_budget_compatible_builds() -> None:
    specifications = [
        (
            FakePart(
                11,
                ProductCategory.CPU,
                "AMD",
                "Ryzen 5 7600",
                "Ryzen 5 7600",
                {"socket": "AM5", "tdp": 65, "cores": 6, "memory": "DDR5"},
            ),
            "12000",
        ),
        (
            FakePart(
                12,
                ProductCategory.MOTHERBOARD,
                "ASUS",
                "B650 ATX",
                "B650 ATX",
                {"socket": "AM5", "memory": "DDR5", "form_factor": "ATX", "m2_slots": 2},
            ),
            "10000",
        ),
        (
            FakePart(
                13,
                ProductCategory.RAM,
                "Corsair",
                "32GB DDR5",
                "32GB DDR5",
                {"type": "DDR5", "capacity_gb": 32},
            ),
            "5000",
        ),
        (
            FakePart(
                14,
                ProductCategory.GPU,
                "MSI",
                "RTX 4060",
                "RTX 4060",
                {
                    "vram": "8GB",
                    "length_mm": 270,
                    "tdp_reference_w": 200,
                    "minimum_psu_w": 550,
                },
            ),
            "22000",
        ),
        (
            FakePart(
                15,
                ProductCategory.STORAGE,
                "WD",
                "NVMe",
                "NVMe SSD",
                {"interface": "NVMe", "capacity_gb": 1000},
            ),
            "4000",
        ),
        (
            FakePart(
                16,
                ProductCategory.CASE,
                "NZXT",
                "ATX Case",
                "ATX Case",
                {
                    "supported_form_factors": ["ITX", "MATX", "ATX"],
                    "max_gpu_mm": 380,
                    "max_cooler_mm": 165,
                },
            ),
            "4000",
        ),
        (
            FakePart(17, ProductCategory.PSU, "Seasonic", "850W", "850W PSU", {"wattage": 850}),
            "7000",
        ),
    ]
    components = [
        PricedComponent(product=part, price_egp=Decimal(price)) for part, price in specifications
    ]

    near = optimize_from_components(
        components,
        budget_egp=Decimal("60000"),
        use_case=BuildUseCase.GAMING,
    )
    assert len(near) == 1
    assert near[0].compatible
    assert near[0].total_egp == Decimal("64000")

    outside = optimize_from_components(
        components,
        budget_egp=Decimal("52000"),
        use_case=BuildUseCase.GAMING,
    )
    assert outside == []


def test_optimizer_enforces_capacity_gpu_and_integrated_graphics_preferences() -> None:
    parts = [
        PricedComponent(
            FakePart(
                51,
                ProductCategory.CPU,
                "AMD",
                "Ryzen 5 7600",
                "AMD Ryzen 5 7600",
                {"socket": "AM5", "tdp": 65, "memory": "DDR5", "integrated_graphics": True},
            ),
            Decimal("10000"),
        ),
        PricedComponent(
            FakePart(
                52,
                ProductCategory.MOTHERBOARD,
                "ASUS",
                "B650",
                "ASUS B650",
                {"socket": "AM5", "memory": "DDR5", "form_factor": "ATX"},
            ),
            Decimal("8000"),
        ),
        PricedComponent(
            FakePart(
                53,
                ProductCategory.RAM,
                "Corsair",
                "8GB",
                "Corsair 8GB DDR5",
                {"type": "DDR5", "capacity_gb": 8},
            ),
            Decimal("3000"),
        ),
        PricedComponent(
            FakePart(
                58,
                ProductCategory.RAM,
                "Corsair",
                "16GB",
                "Corsair 16GB DDR5",
                {"type": "DDR5", "capacity_gb": 16},
            ),
            Decimal("4000"),
        ),
        PricedComponent(
            FakePart(
                54,
                ProductCategory.GPU,
                "NVIDIA",
                "RTX 4060",
                "NVIDIA GeForce RTX 4060 8GB",
                {"vram": "8GB", "length_mm": 250, "tdp": 115},
            ),
            Decimal("18000"),
        ),
        PricedComponent(
            FakePart(
                55,
                ProductCategory.STORAGE,
                "WD",
                "256GB",
                "WD 256GB NVMe",
                {"interface": "NVMe", "capacity_gb": 256},
            ),
            Decimal("2000"),
        ),
        PricedComponent(
            FakePart(
                59,
                ProductCategory.STORAGE,
                "WD",
                "512GB",
                "WD 512GB NVMe",
                {"interface": "NVMe", "capacity_gb": 512},
            ),
            Decimal("2500"),
        ),
        PricedComponent(
            FakePart(
                56,
                ProductCategory.CASE,
                "NZXT",
                "H5",
                "NZXT H5",
                {"form_factor": "ATX", "max_gpu_mm": 300},
            ),
            Decimal("3000"),
        ),
        PricedComponent(
            FakePart(57, ProductCategory.PSU, "Corsair", "650W", "650W PSU", {"wattage": 650}),
            Decimal("3000"),
        ),
    ]

    integrated = optimize_from_components(
        parts,
        budget_egp=Decimal("50000"),
        use_case=BuildUseCase.GAMING,
        gpu_preference=BuildGpuPreference.INTEGRATED,
        ram_gb=8,
        storage_gb=256,
    )
    assert len(integrated) == 1
    assert integrated[0].compatible
    assert integrated[0].compatibility.complete
    assert all(item.product.category != ProductCategory.GPU for item in integrated[0].components)
    ram = next(
        item for item in integrated[0].components if item.product.category == ProductCategory.RAM
    )
    assert ram.product.specs["capacity_gb"] == 8
    storage = next(
        item
        for item in integrated[0].components
        if item.product.category == ProductCategory.STORAGE
    )
    assert storage.product.specs["capacity_gb"] == 256
    assert _score(
        integrated[0].components,
        BuildUseCase.GAMING,
        BuildPriority.MAXIMUM_PERFORMANCE,
    ) > _score(integrated[0].components, BuildUseCase.GAMING, BuildPriority.BALANCED)

    too_much_memory = optimize_from_components(
        parts,
        budget_egp=Decimal("50000"),
        use_case=BuildUseCase.GAMING,
        ram_gb=64,
    )
    assert too_much_memory == []

    closest_memory = optimize_from_components(
        [
            *parts,
            PricedComponent(
                FakePart(
                    60,
                    ProductCategory.RAM,
                    "Corsair",
                    "96GB",
                    "Corsair 96GB DDR5",
                    {"type": "DDR5", "capacity_gb": 96},
                ),
                Decimal("6000"),
            ),
        ],
        budget_egp=Decimal("50000"),
        use_case=BuildUseCase.GAMING,
        ram_gb=128,
    )
    assert len(closest_memory) == 1
    assert closest_memory[0].compatible
    selected_ram = next(
        item
        for item in closest_memory[0].components
        if item.product.category == ProductCategory.RAM
    )
    assert selected_ram.product.specs["capacity_gb"] == 96
    assert any(
        issue.code == "RAM_CAPACITY_FALLBACK" for issue in closest_memory[0].compatibility.issues
    )

    exact_512_storage = optimize_from_components(
        parts,
        budget_egp=Decimal("50000"),
        use_case=BuildUseCase.GAMING,
        gpu_preference=BuildGpuPreference.INTEGRATED,
        ram_gb=8,
        storage_gb=512,
    )
    assert len(exact_512_storage) == 1
    selected_storage = next(
        item
        for item in exact_512_storage[0].components
        if item.product.category == ProductCategory.STORAGE
    )
    assert selected_storage.product.id == 59

    unknown_upgradeability = optimize_from_components(
        parts,
        budget_egp=Decimal("50000"),
        use_case=BuildUseCase.GAMING,
        priority=BuildPriority.UPGRADEABILITY,
        gpu_preference=BuildGpuPreference.INTEGRATED,
        ram_gb=8,
        storage_gb=256,
    )
    assert unknown_upgradeability == []

    amd_only = optimize_from_components(
        parts,
        budget_egp=Decimal("50000"),
        use_case=BuildUseCase.GAMING,
        gpu_preference=BuildGpuPreference.AMD,
    )
    assert amd_only == []

    no_igpu = [item for item in parts if item.product.category != ProductCategory.GPU]
    cpu = no_igpu[0].product
    cpu.specs = {"socket": "AM5", "tdp": 65, "memory": "DDR5", "integrated_graphics": False}
    assert (
        optimize_from_components(
            no_igpu,
            budget_egp=Decimal("50000"),
            use_case=BuildUseCase.GAMING,
            gpu_preference=BuildGpuPreference.INTEGRATED,
        )
        == []
    )


def test_upgradeability_priority_scores_measured_motherboard_headroom() -> None:
    basic = FakePart(
        60,
        ProductCategory.MOTHERBOARD,
        "Board",
        "Basic",
        "Basic motherboard",
        {"m2_slots": "1 x M.2"},
    )
    expandable = FakePart(
        61,
        ProductCategory.MOTHERBOARD,
        "Board",
        "Expandable",
        "Expandable motherboard",
        {
            "m2_slots": "3 x M.2",
            "memory_slots": 4,
            "max_memory_gb": 256,
            "pcie_x16_slots": 2,
        },
    )
    unknown = FakePart(
        62,
        ProductCategory.MOTHERBOARD,
        "Board",
        "Unknown",
        "Motherboard without expansion specs",
        {},
    )
    basic_component = PricedComponent(basic, Decimal("5000"))
    expandable_component = PricedComponent(expandable, Decimal("7000"))

    assert _upgradeability(basic) is not None
    assert _upgradeability(unknown) is None
    assert _score(
        [expandable_component],
        BuildUseCase.STUDENT,
        BuildPriority.UPGRADEABILITY,
    ) > _score(
        [basic_component],
        BuildUseCase.STUDENT,
        BuildPriority.UPGRADEABILITY,
    )
    assert _score(
        [expandable_component],
        BuildUseCase.STUDENT,
        BuildPriority.BALANCED,
    ) == _score([basic_component], BuildUseCase.STUDENT, BuildPriority.BALANCED)


def test_desktop_ranking_priorities_change_scores() -> None:
    efficient_cpu = PricedComponent(
        FakePart(
            63,
            ProductCategory.CPU,
            "AMD",
            "Efficient",
            "8-core efficient CPU",
            {"cores": 8, "tdp": 65, "boost_clock_ghz": 4.5},
        ),
        Decimal("10000"),
    )
    high_power_cpu = PricedComponent(
        FakePart(
            64,
            ProductCategory.CPU,
            "AMD",
            "High power",
            "8-core high-power CPU",
            {"cores": 8, "tdp": 170, "boost_clock_ghz": 4.5},
        ),
        Decimal("20000"),
    )
    faster_cpu = PricedComponent(
        FakePart(
            65,
            ProductCategory.CPU,
            "AMD",
            "Faster",
            "12-core faster CPU",
            {"cores": 12, "tdp": 120, "boost_clock_ghz": 5.2},
        ),
        Decimal("15000"),
    )

    assert _score(
        [faster_cpu],
        BuildUseCase.GAMING,
        BuildPriority.MAXIMUM_PERFORMANCE,
    ) > _score(
        [efficient_cpu],
        BuildUseCase.GAMING,
        BuildPriority.MAXIMUM_PERFORMANCE,
    )
    assert _score(
        [efficient_cpu],
        BuildUseCase.GAMING,
        BuildPriority.QUIET_OPERATION,
    ) > _score(
        [high_power_cpu],
        BuildUseCase.GAMING,
        BuildPriority.QUIET_OPERATION,
    )
    assert _score(
        [efficient_cpu],
        BuildUseCase.GAMING,
        BuildPriority.BEST_VALUE,
    ) > _score(
        [high_power_cpu],
        BuildUseCase.GAMING,
        BuildPriority.BEST_VALUE,
    )


def test_desktop_usage_changes_cpu_vs_gpu_ranking() -> None:
    gpu_focused = [
        PricedComponent(
            FakePart(65, ProductCategory.CPU, "AMD", "CPU", "4-core CPU", {"cores": 4}),
            Decimal("10000"),
        ),
        PricedComponent(
            FakePart(
                66,
                ProductCategory.GPU,
                "NVIDIA",
                "GPU",
                "8GB GPU",
                {"vram": "8GB", "tdp": 200},
            ),
            Decimal("10000"),
        ),
    ]
    cpu_focused = [
        PricedComponent(
            FakePart(67, ProductCategory.CPU, "AMD", "CPU", "32-core CPU", {"cores": 32}),
            Decimal("10000"),
        ),
        PricedComponent(
            FakePart(
                68,
                ProductCategory.GPU,
                "NVIDIA",
                "GPU",
                "2GB GPU",
                {"vram": "2GB", "tdp": 50},
            ),
            Decimal("10000"),
        ),
    ]

    assert _score(
        gpu_focused,
        BuildUseCase.GAMING,
    ) > _score(cpu_focused, BuildUseCase.GAMING)
    assert _score(
        cpu_focused,
        BuildUseCase.ENGINEERING,
    ) > _score(gpu_focused, BuildUseCase.ENGINEERING)


def test_gaming_rank_prioritizes_gpu_over_excess_cpu_and_ram() -> None:
    stronger_gpu_build = [
        PricedComponent(
            FakePart(74, ProductCategory.GPU, "AMD", "RX 9070 XT", "RX 9070 XT", {"vram": "16GB"}),
            Decimal("50000"),
        ),
        PricedComponent(
            FakePart(
                75,
                ProductCategory.CPU,
                "AMD",
                "Ryzen 7",
                "Ryzen 7 CPU",
                {"cores": 8, "boost_clock_ghz": 4.6},
            ),
            Decimal("10000"),
        ),
        PricedComponent(
            FakePart(76, ProductCategory.RAM, "Test", "16GB", "16GB RAM", {"capacity_gb": 16}),
            Decimal("3000"),
        ),
    ]
    stronger_cpu_build = [
        PricedComponent(
            FakePart(77, ProductCategory.GPU, "NVIDIA", "RTX 5050", "RTX 5050", {"vram": "8GB"}),
            Decimal("25000"),
        ),
        PricedComponent(
            FakePart(
                78,
                ProductCategory.CPU,
                "Intel",
                "Core i9",
                "Core i9 CPU",
                {"cores": 24, "boost_clock_ghz": 6.0},
            ),
            Decimal("25000"),
        ),
        PricedComponent(
            FakePart(79, ProductCategory.RAM, "Test", "64GB", "64GB RAM", {"capacity_gb": 64}),
            Decimal("30000"),
        ),
    ]

    assert _score(stronger_gpu_build, BuildUseCase.GAMING) > _score(
        stronger_cpu_build,
        BuildUseCase.GAMING,
    )
    assert _score(
        [
            PricedComponent(
                FakePart(80, ProductCategory.RAM, "Test", "32GB", "32GB", {"capacity_gb": 32}),
                Decimal("1"),
            )
        ],
        BuildUseCase.GAMING,
    ) == _score(
        [
            PricedComponent(
                FakePart(81, ProductCategory.RAM, "Test", "64GB", "64GB", {"capacity_gb": 64}),
                Decimal("1"),
            )
        ],
        BuildUseCase.GAMING,
    )


def test_compatibility_flags_every_hard_conflict() -> None:
    report = evaluate_build(list(_parts().values()))

    assert report.complete is True
    assert report.compatible is False
    codes = {issue.code for issue in report.issues}
    assert {
        "CPU_SOCKET_MISMATCH",
        "RAM_TYPE_MISMATCH",
        "CASE_FORM_FACTOR_MISMATCH",
        "GPU_TOO_LONG",
        "COOLER_TOO_TALL",
        "COOLER_UNDERSIZED",
        "PSU_UNDERSIZED",
        "STORAGE_NO_M2",
    } <= codes
    assert report.estimated_load_w == 578
    assert report.recommended_psu_w == 800


def test_compatibility_infers_motherboard_and_case_form_factors_from_names() -> None:
    motherboard = FakePart(
        71,
        ProductCategory.MOTHERBOARD,
        "MSI",
        "B760M-E",
        "MSI PRO B760M-E DDR4 Motherboard",
        {"socket": "LGA1700", "memory": "DDR4"},
    )
    case = FakePart(
        72,
        ProductCategory.CASE,
        "DarkFlash",
        "D275M",
        "DarkFlash D275M M-ATX Case",
        {"form_factor": "ATX"},
    )

    micro_atx_report = evaluate_build([motherboard, case])
    assert {
        "MOTHERBOARD_FORM_FACTOR_UNKNOWN",
        "CASE_FORM_FACTOR_UNKNOWN",
        "CASE_FORM_FACTOR_MISMATCH",
    }.isdisjoint(issue.code for issue in micro_atx_report.issues)

    atx_board = FakePart(
        73,
        ProductCategory.MOTHERBOARD,
        "ASUS",
        "Z790",
        "ASUS Z790 ATX Motherboard",
        {"socket": "LGA1700", "memory": "DDR5", "form_factor": "ATX"},
    )
    atx_report = evaluate_build([atx_board, case])
    assert "CASE_FORM_FACTOR_MISMATCH" in {issue.code for issue in atx_report.issues}


def test_gpu_tier_affects_performance_but_power_draw_does_not() -> None:
    low_tier = FakePart(
        21,
        ProductCategory.GPU,
        "NVIDIA",
        "RTX 3050",
        "RTX 3050",
        {"vram": "6GB", "tdp": 70},
    )
    high_tier = FakePart(
        22,
        ProductCategory.GPU,
        "AMD",
        "RX 9070 XT",
        "RX 9070 XT",
        {"vram": "16GB", "tdp_reference_w": 304},
    )
    unknown_gpu = FakePart(
        24,
        ProductCategory.GPU,
        "Unknown",
        "Unrated GPU",
        "Unrated GPU",
        {"vram": "16GB"},
    )
    high_power_low_tier = FakePart(
        23,
        ProductCategory.GPU,
        "NVIDIA",
        "RTX 3050",
        "RTX 3050",
        {"vram": "6GB", "tdp_reference_w": 600},
    )

    assert _performance(high_tier) > _performance(low_tier)
    assert _performance(unknown_gpu) < _performance(high_tier)
    assert _performance(low_tier) == _performance(high_power_low_tier)
    assert _performance(high_tier) <= 100


def test_storage_and_power_supply_scores_cannot_dominate_build_performance() -> None:
    small_storage = FakePart(
        24,
        ProductCategory.STORAGE,
        "Test",
        "512GB",
        "512GB NVMe",
        {"capacity_gb": 512},
    )
    large_storage = FakePart(
        25,
        ProductCategory.STORAGE,
        "Test",
        "4TB",
        "4TB NVMe",
        {"capacity_gb": 4096},
    )
    basic_psu = FakePart(26, ProductCategory.PSU, "Test", "650W", "650W", {"wattage": 650})
    oversized_psu = FakePart(27, ProductCategory.PSU, "Test", "2500W", "2500W", {"wattage": 2500})

    assert 0 <= _performance(small_storage) < _performance(large_storage) <= 100
    assert _performance(basic_psu) == _performance(oversized_psu) == 0


def test_optimizer_pruning_keeps_a_budget_fit_path_for_each_gpu() -> None:
    fast_gpu = FakePart(800, ProductCategory.GPU, "NVIDIA", "RTX 5090", "RTX 5090", {})
    modest_gpu = FakePart(801, ProductCategory.GPU, "NVIDIA", "RTX 3050", "RTX 3050", {})
    modest_cpu = FakePart(802, ProductCategory.CPU, "AMD", "Ryzen 3", "4-core CPU", {"cores": 4})
    partials = [
        (
            (
                PricedComponent(fast_gpu, Decimal("40000")),
                PricedComponent(
                    FakePart(
                        900 + index,
                        ProductCategory.CPU,
                        "AMD",
                        "Ryzen 9",
                        "16-core CPU",
                        {"cores": 16},
                    ),
                    Decimal("10000"),
                ),
            ),
            Decimal("50000") + index,
        )
        for index in range(160)
    ]
    partials.append(
        (
            (
                PricedComponent(modest_gpu, Decimal("16000")),
                PricedComponent(modest_cpu, Decimal("74000")),
            ),
            Decimal("90000"),
        )
    )

    retained = _prune(partials, BuildUseCase.GAMING, 160)

    assert any(
        component.product.id == modest_gpu.id for partial, _ in retained for component in partial
    )


def test_candidate_selection_keeps_high_performance_gpu_options() -> None:
    low_tier = [
        PricedComponent(
            FakePart(
                id,
                ProductCategory.GPU,
                "NVIDIA",
                "GTX 1650",
                "GTX 1650",
                {"vram": "4GB", "tdp": 75},
            ),
            Decimal(1000 + id),
        )
        for id in range(20, 40)
    ]
    high_tier = PricedComponent(
        FakePart(
            40,
            ProductCategory.GPU,
            "NVIDIA",
            "RTX 5090",
            "RTX 5090",
            {"vram": "32GB", "tdp_reference_w": 575},
        ),
        Decimal("450000"),
    )

    selected = _select_candidates([*low_tier, high_tier])

    assert high_tier in selected


def test_partial_build_reports_missing_parts_without_a_conflict() -> None:
    cpu = _parts()["cpu"]
    report = evaluate_build([cpu])

    assert report.compatible is True
    assert report.complete is False
    codes = {issue.code for issue in report.issues}
    assert "MISSING_COMPONENT" in codes
    assert not [issue for issue in report.issues if issue.severity == "error"]
    assert has_partial_conflict([cpu]) is False


def test_reference_gpu_power_uses_estimate_and_enforces_manufacturer_psu_floor() -> None:
    parts = list(_parts().values())
    gpu = parts[3]
    gpu.specs = {
        "vram": "16GB",
        "length_mm": 350,
        "tdp_reference_w": 220,
        "minimum_psu_w": 650,
    }

    report = evaluate_build(parts)

    assert report.estimated_load_w == 498
    assert report.recommended_psu_w == 650
    assert "GPU_POWER_REFERENCE" not in {issue.code for issue in report.issues}
    assert "PSU_UNDERSIZED" in {issue.code for issue in report.issues}


async def _ids_by_slug(db: AsyncSession) -> dict[str, int]:
    rows = (await db.scalars(select(Product))).all()
    return {product.slug: product.id for product in rows}


async def test_validate_seed_build(client: AsyncClient, db: AsyncSession, seeded: None) -> None:
    ids = await _ids_by_slug(db)
    components = [
        ids["ryzen-5-7600"],
        ids["b650m-k"],
        ids["ddr5-16g-6000"],
        ids["rtx-4060-windforce"],
        ids["ssd-1tb-nvme"],
        ids["case-nzxt-h5"],
        ids["cooler-peerless-assassin-120-se"],
        ids["psu-750w-gold"],
    ]

    response = await client.post("/api/v1/builder/validate", json={"product_ids": components})
    assert response.status_code == 200, response.text
    body = response.json()

    assert body["compatible"] is True
    assert body["complete"] is True
    assert Decimal(body["total_egp"]) > 0
    assert len(body["components"]) == 8
    assert [part["category"] for part in body["components"]] == [
        "cpu",
        "motherboard",
        "ram",
        "gpu",
        "storage",
        "case",
        "cooler",
        "psu",
    ]
    assert not [issue for issue in body["issues"] if issue["severity"] == "error"]


async def test_validate_rejects_bad_selections(client: AsyncClient, seeded: None) -> None:
    unknown = await client.post("/api/v1/builder/validate", json={"product_ids": [999_999]})
    assert unknown.status_code == 422

    duplicate_id = await client.post("/api/v1/builder/validate", json={"product_ids": [1, 1]})
    assert duplicate_id.status_code == 422
    assert "twice" in duplicate_id.json()["detail"]

    # Two CPUs are different ids but the same slot.
    two_cpus = await client.post("/api/v1/builder/validate", json={"product_ids": [1, 2]})
    assert two_cpus.status_code == 422
    assert "Only one cpu" in two_cpus.json()["detail"]

    empty = await client.post("/api/v1/builder/validate", json={"product_ids": []})
    assert empty.status_code == 422


async def test_optimize_returns_builds_within_budget(client: AsyncClient, seeded: None) -> None:
    response = await client.post(
        "/api/v1/builder/optimize",
        json={"budget_egp": "60000", "use_case": "gaming", "max_results": 3},
    )
    assert response.status_code == 200, response.text
    body = response.json()

    assert body["use_case"] == "gaming"
    assert len(body["builds"]) >= 1
    assert Decimal(body["lower_budget_egp"]) < Decimal("60000")
    assert Decimal(body["upper_budget_egp"]) > Decimal("60000")
    assert Decimal(body["minimum_budget_egp"]) <= Decimal("60000")
    for build in body["builds"]:
        assert build["compatible"] is True
        assert build["complete"] is True
        assert Decimal(build["total_egp"]) <= Decimal("60000")
        assert build["explanation"]
        assert build["explanation_source"] == "deterministic"
        assert {source["url"] for source in build["sources"]} == {
            part["offer_url"] for part in build["components"] if part["offer_url"] is not None
        }
        assert {part["category"] for part in build["components"]} == {
            "cpu",
            "motherboard",
            "ram",
            "gpu",
            "storage",
            "case",
            "cooler",
            "psu",
        }

    impossible = await client.post(
        "/api/v1/builder/optimize",
        json={"budget_egp": "1000", "use_case": "student"},
    )
    assert impossible.status_code == 200
    assert impossible.json()["builds"] == []


@pytest.mark.parametrize("use_case", list(BuildUseCase))
@pytest.mark.parametrize("priority", list(BuildPriority))
@pytest.mark.parametrize("gpu_preference", list(BuildGpuPreference))
@pytest.mark.parametrize(
    "budget",
    ["1000", "25000", "50000", "85000", "100000", "200000"],
)
async def test_optimizer_builds_are_complete_compatible_and_ranked(
    client: AsyncClient,
    seeded: None,
    use_case: BuildUseCase,
    priority: BuildPriority,
    gpu_preference: BuildGpuPreference,
    budget: str,
) -> None:
    budget_egp = Decimal(budget)
    response = await client.post(
        "/api/v1/builder/optimize",
        json={
            "budget_egp": str(budget_egp),
            "use_case": use_case.value,
            "priority": priority.value,
            "gpu_preference": gpu_preference.value,
            "max_results": 3,
        },
    )
    assert response.status_code == 200, response.text
    builds = response.json()["builds"]
    assert len(builds) <= 3

    rank_keys = []
    for build in builds:
        assert build["compatible"] is True
        assert build["complete"] is True
        assert math.isfinite(build["score"])
        total = Decimal(build["total_egp"])
        component_total = sum(
            (Decimal(part["price_egp"]) for part in build["components"]),
            start=Decimal("0"),
        )
        assert total == component_total
        expected_categories = {
            "cpu",
            "motherboard",
            "ram",
            "storage",
            "case",
            "cooler",
            "psu",
        }
        if gpu_preference != BuildGpuPreference.INTEGRATED:
            expected_categories.add("gpu")
        assert {part["category"] for part in build["components"]} == expected_categories
        rank_keys.append((-build["score"], total))

    assert rank_keys == sorted(rank_keys)
    if builds and any(Decimal(build["total_egp"]) <= budget_egp for build in builds):
        assert all(Decimal(build["total_egp"]) <= budget_egp for build in builds)
    else:
        assert all(Decimal(build["total_egp"]) <= budget_egp * Decimal("1.20") for build in builds)


def test_optimizer_selects_performance_over_excess_storage_and_psu() -> None:
    specifications = [
        (
            FakePart(
                100,
                ProductCategory.CPU,
                "AMD",
                "Ryzen 7",
                "Ryzen 7 CPU",
                {
                    "socket": "AM5",
                    "memory": "DDR5",
                    "cores": 8,
                    "boost_clock_ghz": 5.0,
                    "tdp": 120,
                },
            ),
            "10000",
        ),
        (
            FakePart(
                101,
                ProductCategory.MOTHERBOARD,
                "Test",
                "AM5 ATX",
                "AM5 ATX motherboard",
                {
                    "socket": "AM5",
                    "memory": "DDR5",
                    "form_factor": "ATX",
                    "m2_slots": 2,
                },
            ),
            "8000",
        ),
        (
            FakePart(
                102,
                ProductCategory.RAM,
                "Test",
                "32GB DDR5",
                "32GB DDR5",
                {"type": "DDR5", "capacity_gb": 32},
            ),
            "5000",
        ),
        (
            FakePart(
                103,
                ProductCategory.GPU,
                "NVIDIA",
                "RTX 3050",
                "RTX 3050",
                {"vram": "6GB", "tdp": 70, "minimum_psu_w": 450, "length_mm": 220},
            ),
            "20000",
        ),
        (
            FakePart(
                104,
                ProductCategory.GPU,
                "NVIDIA",
                "RTX 5070",
                "RTX 5070",
                {"vram": "12GB", "tdp": 250, "minimum_psu_w": 650, "length_mm": 300},
            ),
            "40000",
        ),
        *[
            (
                FakePart(
                    105 + index,
                    ProductCategory.STORAGE,
                    "Test",
                    f"{capacity}GB",
                    f"{capacity}GB NVMe",
                    {"interface": "NVMe", "capacity_gb": capacity},
                ),
                price,
            )
            for index, (capacity, price) in enumerate(((1024, "5000"), (4096, "25000")))
        ],
        (
            FakePart(
                107,
                ProductCategory.CASE,
                "Test",
                "ATX",
                "ATX case",
                {
                    "supported_form_factors": ["ATX"],
                    "max_gpu_mm": 380,
                    "max_cooler_mm": 165,
                },
            ),
            "5000",
        ),
        (
            FakePart(
                108,
                ProductCategory.COOLER,
                "Test",
                "AM5 cooler",
                "AM5 cooler",
                {"sockets": "AM5", "height_mm": 150, "tdp_rating": 200},
            ),
            "2000",
        ),
        *[
            (
                FakePart(
                    109 + index,
                    ProductCategory.PSU,
                    "Test",
                    f"{wattage}W",
                    f"{wattage}W PSU",
                    {"wattage": wattage},
                ),
                price,
            )
            for index, (wattage, price) in enumerate(((750, "6000"), (2500, "29000")))
        ],
    ]
    components = [
        PricedComponent(product=product, price_egp=Decimal(price))
        for product, price in specifications
    ]

    builds = optimize_from_components(
        components,
        budget_egp=Decimal("100000"),
        use_case=BuildUseCase.GAMING,
        max_results=5,
    )

    assert builds
    assert all(build.compatible and build.compatibility.complete for build in builds)
    assert all(build.total_egp <= Decimal("100000") for build in builds)
    top = builds[0]
    chosen_gpu = next(
        component.product
        for component in top.components
        if component.product.category == ProductCategory.GPU
    )
    chosen_storage = next(
        component.product
        for component in top.components
        if component.product.category == ProductCategory.STORAGE
    )
    chosen_psu = next(
        component.product
        for component in top.components
        if component.product.category == ProductCategory.PSU
    )
    assert chosen_gpu.model == "RTX 5070"
    assert chosen_storage.specs["capacity_gb"] == 1024
    assert chosen_psu.specs["wattage"] == 750


async def test_saved_build_crud_and_ownership(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    ids = await _ids_by_slug(db)
    components = [
        ids["ryzen-5-7600"],
        ids["b650m-k"],
        ids["ddr5-16g-6000"],
        ids["rtx-4060-windforce"],
        ids["ssd-1tb-nvme"],
        ids["case-nzxt-h5"],
        ids["cooler-peerless-assassin-120-se"],
        ids["psu-750w-gold"],
    ]

    created = await client.post(
        "/api/v1/builder/builds",
        json={"name": "Gaming starter", "product_ids": components},
    )
    assert created.status_code == 201, created.text
    build = created.json()
    build_id = build["id"]
    assert build["name"] == "Gaming starter"
    assert build["report"]["compatible"] is True
    assert len(build["product_ids"]) == 8

    listed = await client.get("/api/v1/builder/builds")
    assert listed.status_code == 200
    assert [item["id"] for item in listed.json()] == [build_id]

    recommendations = await client.get("/api/v1/builder/recommendations")
    assert recommendations.status_code == 200
    legacy_item = recommendations.json()[0]
    assert legacy_item["id"] == f"build-{build_id}"
    assert legacy_item["payload"]["product_ids"] == components
    patched_legacy = await client.patch(
        f"/api/v1/builder/recommendations/build-{build_id}",
        json={
            "name": "Updated gaming starter",
            "payload": {"product_ids": components},
        },
    )
    assert patched_legacy.status_code == 200, patched_legacy.text
    assert patched_legacy.json()["name"] == "Updated gaming starter"
    assert patched_legacy.json()["payload"]["product_ids"] == components

    detail = await client.get(f"/api/v1/builder/builds/{build_id}")
    assert detail.status_code == 200
    assert detail.json()["report"]["complete"] is True

    renamed = await client.patch(
        f"/api/v1/builder/builds/{build_id}", json={"name": "Gaming starter v2"}
    )
    assert renamed.status_code == 200
    assert renamed.json()["name"] == "Gaming starter v2"

    # Another Firebase identity must not see or modify the build.
    async def other_identity() -> dict:
        return {"uid": "another-user", "sub": "another-user"}

    app.dependency_overrides[decode_token] = other_identity
    hidden = await client.get(f"/api/v1/builder/builds/{build_id}")
    assert hidden.status_code == 404
    hidden_list = await client.get("/api/v1/builder/builds")
    assert hidden_list.json() == []

    app.dependency_overrides[decode_token] = lambda: {
        "uid": "test-firebase-uid",
        "sub": "test-firebase-uid",
        "email": "tester@example.com",
        "name": "Test User",
    }
    deleted = await client.delete(f"/api/v1/builder/builds/{build_id}")
    assert deleted.status_code == 204
    gone = await client.get(f"/api/v1/builder/builds/{build_id}")
    assert gone.status_code == 404


async def test_saved_build_rejects_incomplete_and_incompatible(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    ids = await _ids_by_slug(db)
    incomplete = await client.post(
        "/api/v1/builder/builds",
        json={"name": "Draft", "product_ids": [ids["ryzen-5-7600"]]},
    )
    assert incomplete.status_code == 422
    assert "complete build" in incomplete.json()["detail"]

    conflicting = await client.post(
        "/api/v1/builder/builds",
        json={
            "name": "Conflicting",
            "product_ids": [
                ids["ryzen-5-7600"],
                ids["z790-a"],
                ids["ddr5-16g-6000"],
                ids["rtx-4060-windforce"],
                ids["ssd-1tb-nvme"],
                ids["case-nzxt-h5"],
                ids["cooler-peerless-assassin-120-se"],
                ids["psu-750w-gold"],
            ],
        },
    )
    assert conflicting.status_code == 422
    assert "compatibility conflicts" in conflicting.json()["detail"]


async def test_saved_recommendations_sync_desktop_and_laptop_snapshots(
    client: AsyncClient, db: AsyncSession, seeded: None
) -> None:
    ids = await _ids_by_slug(db)
    product_ids = [
        ids["ryzen-5-7600"],
        ids["b650m-k"],
        ids["ddr5-16g-6000"],
        ids["rtx-4060-windforce"],
        ids["ssd-1tb-nvme"],
        ids["case-nzxt-h5"],
        ids["cooler-peerless-assassin-120-se"],
        ids["psu-750w-gold"],
    ]
    laptop = await client.post(
        "/api/v1/builder/recommendations",
        json={
            "name": "Laptop pick",
            "kind": "laptop",
            "payload": {"laptop_id": "victus-15", "price_egp": 42000},
        },
    )
    assert laptop.status_code == 201, laptop.text
    laptop_id = laptop.json()["id"]

    duplicate_laptop = await client.post(
        "/api/v1/builder/recommendations",
        json={
            "name": "Duplicate laptop pick",
            "kind": "laptop",
            "payload": {"laptop_id": "victus-15", "price_egp": 42000},
        },
    )
    assert duplicate_laptop.status_code == 201, duplicate_laptop.text
    assert duplicate_laptop.json()["id"] == laptop_id
    assert duplicate_laptop.json()["name"] == "Laptop pick"

    desktop = await client.post(
        "/api/v1/builder/recommendations",
        json={
            "name": "Desktop pick",
            "kind": "desktop",
            "payload": {"product_ids": product_ids, "total_egp": 35000},
        },
    )
    assert desktop.status_code == 201, desktop.text

    desktop_id = desktop.json()["id"]
    updated = await client.patch(
        f"/api/v1/builder/recommendations/{desktop_id}",
        json={
            "name": "Updated desktop",
            "payload": {"product_ids": product_ids},
        },
    )
    assert updated.status_code == 200, updated.text
    assert updated.json()["name"] == "Updated desktop"
    assert updated.json()["payload"]["product_ids"] == product_ids
    assert updated.json()["payload"]["components"]

    incomplete = await client.post(
        "/api/v1/builder/recommendations",
        json={
            "name": "Incomplete desktop",
            "kind": "desktop",
            "payload": {"product_ids": [ids["ryzen-5-7600"]]},
        },
    )
    assert incomplete.status_code == 422
    assert "complete build" in incomplete.json()["detail"]

    listed = await client.get("/api/v1/builder/recommendations")
    assert listed.status_code == 200
    assert {item["name"] for item in listed.json()} == {
        "Laptop pick",
        "Updated desktop",
    }

    async def other_identity() -> dict:
        return {"uid": "another-user", "sub": "another-user"}

    app.dependency_overrides[decode_token] = other_identity
    hidden = await client.get("/api/v1/builder/recommendations")
    assert hidden.json() == []
    hidden_delete = await client.delete(f"/api/v1/builder/recommendations/{laptop_id}")
    assert hidden_delete.status_code == 404
    hidden_update = await client.patch(
        f"/api/v1/builder/recommendations/{desktop_id}",
        json={"name": "Not mine"},
    )
    assert hidden_update.status_code == 404

    app.dependency_overrides[decode_token] = lambda: {
        "uid": "test-firebase-uid",
        "sub": "test-firebase-uid",
        "email": "tester@example.com",
        "name": "Test User",
    }
    deleted = await client.delete(f"/api/v1/builder/recommendations/{laptop_id}")
    assert deleted.status_code == 204
    assert {
        item["name"] for item in (await client.get("/api/v1/builder/recommendations")).json()
    } == {"Updated desktop"}


async def test_saved_recommendation_rejects_oversized_payload(
    client: AsyncClient,
) -> None:
    response = await client.post(
        "/api/v1/builder/recommendations",
        json={
            "name": "Too large",
            "kind": "laptop",
            "payload": {"description": "x" * 33_000},
        },
    )
    assert response.status_code == 422
