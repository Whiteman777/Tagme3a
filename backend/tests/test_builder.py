"""M4 PC builder tests: deterministic rules, validation, optimizer, saved builds."""

from dataclasses import dataclass
from decimal import Decimal

from httpx import AsyncClient
from sqlalchemy import select

from app.core.db import AsyncSession
from app.core.security import decode_token
from app.main import app
from app.models.catalog import Product, ProductCategory
from app.schemas.builder import BuildUseCase
from app.services.builder import PricedComponent, optimize_from_components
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
                {"vram": "8GB", "length_mm": 270, "tdp": 200},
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
                {"form_factor": "ATX", "max_gpu_mm": 320, "max_cooler_mm": 175},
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
    assert report.estimated_load_w == 505
    assert report.recommended_psu_w == 700


def test_partial_build_reports_missing_parts_without_a_conflict() -> None:
    cpu = _parts()["cpu"]
    report = evaluate_build([cpu])

    assert report.compatible is True
    assert report.complete is False
    codes = {issue.code for issue in report.issues}
    assert "MISSING_COMPONENT" in codes
    assert not [issue for issue in report.issues if issue.severity == "error"]
    assert has_partial_conflict([cpu]) is False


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
    for build in body["builds"]:
        assert build["compatible"] is True
        assert build["complete"] is True
        assert Decimal(build["total_egp"]) <= Decimal("60000")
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
