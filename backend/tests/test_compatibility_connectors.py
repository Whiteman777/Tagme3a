from types import SimpleNamespace
from typing import Any

from app.models.catalog import ProductCategory
from app.services.compatibility import evaluate_build


def _part(
    product_id: int,
    category: ProductCategory,
    specs: dict[str, Any],
) -> SimpleNamespace:
    return SimpleNamespace(
        id=product_id,
        category=category,
        brand="Test",
        model=f"part-{product_id}",
        name=f"part-{product_id}",
        specs=specs,
    )


def _connector_issues(gpu_connectors: str, psu_connectors: str) -> list[str]:
    report = evaluate_build(
        [
            _part(
                1,
                ProductCategory.GPU,
                {"required_power_connectors": gpu_connectors},
            ),
            _part(
                2,
                ProductCategory.PSU,
                {"wattage": 850, "pcie_connectors": psu_connectors},
            ),
        ]
    )
    return [issue.code for issue in report.issues]


def test_rejects_insufficient_gpu_power_connectors() -> None:
    assert "PSU_CONNECTOR_MISMATCH" in _connector_issues(
        "2 x 8-pin",
        "1 x 6+2-pin",
    )


def test_accepts_two_six_plus_two_connectors_for_two_eight_pin_gpu_inputs() -> None:
    assert "PSU_CONNECTOR_MISMATCH" not in _connector_issues(
        "2 x 8-pin",
        "2 x PCIe 6+2-pin",
    )


def test_does_not_treat_a_12vhpwr_cable_as_an_eight_pin_connector() -> None:
    assert "PSU_CONNECTOR_MISMATCH" in _connector_issues(
        "1 x 12VHPWR",
        "1 x 8-pin",
    )
