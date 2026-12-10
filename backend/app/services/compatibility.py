"""Deterministic PC build compatibility rules.

Every decision is a rule over curated ``Product.specs``. No AI model decides
compatibility, ranking or pricing; unknown spec values surface as warnings so a
reviewer can improve the catalog instead of guessing.
"""

from __future__ import annotations

import math
import re
from collections.abc import Sequence
from dataclasses import dataclass
from typing import Any, Protocol

from app.models.catalog import ProductCategory

BUILDER_CATEGORIES: tuple[ProductCategory, ...] = (
    ProductCategory.CPU,
    ProductCategory.MOTHERBOARD,
    ProductCategory.RAM,
    ProductCategory.GPU,
    ProductCategory.STORAGE,
    ProductCategory.CASE,
    ProductCategory.COOLER,
    ProductCategory.PSU,
)

REQUIRED_CATEGORIES: tuple[ProductCategory, ...] = (
    ProductCategory.CPU,
    ProductCategory.MOTHERBOARD,
    ProductCategory.RAM,
    ProductCategory.GPU,
    ProductCategory.STORAGE,
    ProductCategory.CASE,
    ProductCategory.PSU,
)

CATEGORY_ORDER: dict[ProductCategory, int] = {
    category: index for index, category in enumerate(BUILDER_CATEGORIES)
}

_FORM_FACTOR_RANK = {"ITX": 1, "MATX": 2, "ATX": 3, "EATX": 4}
_PSU_HEADROOM = 1.3
_PSU_ROUNDING_W = 50


class ComponentLike(Protocol):
    """The subset of a catalog product needed by compatibility rules."""

    id: int
    category: ProductCategory
    brand: str
    model: str
    name: str
    specs: dict[str, Any]


@dataclass(frozen=True)
class BuildIssue:
    severity: str
    code: str
    message: str
    components: tuple[str, ...] = ()


@dataclass(frozen=True)
class CompatibilityReport:
    compatible: bool
    complete: bool
    issues: tuple[BuildIssue, ...]
    estimated_load_w: int | None = None
    recommended_psu_w: int | None = None


def _specs(product: ComponentLike) -> dict[str, Any]:
    raw = getattr(product, "specs", None) or {}
    return {str(key).casefold(): value for key, value in raw.items()}


def _spec(product: ComponentLike, *names: str) -> Any:
    specs = _specs(product)
    for name in names:
        value = specs.get(name.casefold())
        if value not in (None, "", [], {}):
            return value
    return None


def _number(value: Any) -> float | None:
    if value is None or isinstance(value, bool):
        return None
    if isinstance(value, (int, float)):
        return float(value)
    match = re.search(r"-?\d+(?:\.\d+)?", str(value))
    return float(match.group()) if match else None


def _int(value: Any) -> int | None:
    number = _number(value)
    return None if number is None else int(round(number))


def _socket(value: Any) -> str | None:
    if value is None:
        return None
    return re.sub(r"[\s_-]+", "", str(value)).upper()


def _socket_list(value: Any) -> set[str]:
    if value is None:
        return set()
    if isinstance(value, (list, tuple, set)):
        parts = [str(part) for part in value]
    else:
        parts = re.split(r"[,/|]", str(value))
    return {socket for part in parts if (socket := _socket(part)) is not None}


def _memory_types(value: Any) -> set[str]:
    if value is None:
        return set()
    text = str(value).upper()
    return {kind for kind in ("DDR4", "DDR5") if kind in text}


def _form_factor(value: Any) -> str | None:
    if value is None:
        return None
    text = str(value).casefold()
    if "eatx" in text or "e-atx" in text:
        return "EATX"
    if "itx" in text:
        return "ITX"
    if "matx" in text or "m-atx" in text or ("micro" in text and "atx" in text):
        return "MATX"
    if "atx" in text:
        return "ATX"
    return None


def _form_factor_list(value: Any) -> set[str]:
    if value is None:
        return set()
    if isinstance(value, (list, tuple, set)):
        parts = [str(part) for part in value]
    else:
        parts = re.split(r"[,/|]", str(value))
    return {ff for part in parts if (ff := _form_factor(part)) is not None}


def _motherboard_form_factor(product: ComponentLike) -> str | None:
    form_factor = _form_factor(_spec(product, "form_factor", "board_form_factor"))
    if form_factor is not None:
        return form_factor

    name = f"{product.brand} {product.model} {product.name}"
    form_factor = _form_factor(name)
    if form_factor is not None:
        return form_factor
    if re.search(r"\b[ABHZX]\d{3}M\b", name, re.IGNORECASE):
        return "MATX"
    return None


def _case_form_factor(product: ComponentLike) -> str | None:
    name_form_factor = _form_factor(f"{product.model} {product.name}")
    if name_form_factor is not None:
        return name_form_factor
    return _form_factor(_spec(product, "form_factor", "case_form_factor"))


def has_integrated_graphics(cpu: ComponentLike) -> bool:
    value = _spec(cpu, "integrated_graphics", "has_integrated_graphics", "igpu")
    if isinstance(value, bool):
        return value
    if value is not None:
        normalized = str(value).strip().casefold()
        if normalized in {"yes", "true", "integrated", "present"}:
            return True
        if normalized in {"no", "false", "none", "discrete only"}:
            return False

    text = f"{cpu.brand} {cpu.model} {cpu.name}".upper()
    intel = re.search(
        r"\b(?:CORE\s*)?I[3579]\s*[- ]?(\d{4,5})([A-Z]*)\b",
        text,
    )
    if intel:
        return "F" not in intel.group(2)

    ryzen = re.search(r"\bRYZEN\s+[3579]\s+(\d{4,5})([A-Z]*)\b", text)
    if ryzen:
        generation = int(ryzen.group(1)[0])
        suffix = ryzen.group(2)
        if "F" in suffix:
            return False
        if "G" in suffix:
            return True
        return generation >= 7
    return False


def _storage_interface(value: Any) -> str | None:
    if value is None:
        return None
    text = str(value).casefold()
    if "nvme" in text or "m.2" in text or "m2" in text:
        return "NVME"
    if "sata" in text:
        return "SATA"
    return None


def _power_connector_counts(value: Any) -> dict[str, int]:
    if value is None:
        return {}
    if isinstance(value, (list, tuple, set)):
        text = ", ".join(str(part) for part in value)
    else:
        text = str(value)
    counts: dict[str, int] = {}
    pattern = re.compile(
        r"(?:(\d+)\s*[x×]\s*)?(?:pcie[\s-]*)?"
        r"(12v[\s-]*(?:2x6|hpwr)?|16[\s-]*pin|6\s*\+\s*2[\s-]*pin|"
        r"8[\s-]*pin|6[\s-]*pin)",
        re.IGNORECASE,
    )
    for match in pattern.finditer(text):
        connector = re.sub(r"[^a-z0-9+]", "", match.group(2).casefold())
        if connector in {"16pin", "12vhpwr"}:
            connector = "12vhpwr"
        elif connector == "12v2x6":
            connector = "12v2x6"
        elif connector in {"6+2pin", "8pin"}:
            connector = "8pin"
        else:
            connector = "6pin"
        count = int(match.group(1) or "1")
        counts[connector] = counts.get(connector, 0) + count
    return counts


def _issue(
    severity: str,
    code: str,
    message: str,
    *components: str,
) -> BuildIssue:
    return BuildIssue(
        severity=severity,
        code=code,
        message=message,
        components=tuple(sorted(components)),
    )


def _sorted_issues(issues: Sequence[BuildIssue]) -> tuple[BuildIssue, ...]:
    return tuple(
        sorted(
            issues,
            key=lambda issue: (
                0 if issue.severity == "error" else 1,
                issue.code,
                issue.components,
                issue.message,
            ),
        )
    )


def evaluate_build(components: Sequence[ComponentLike]) -> CompatibilityReport:
    """Evaluate a complete or partial build using only deterministic rules."""
    by_category: dict[ProductCategory, ComponentLike] = {}
    issues: list[BuildIssue] = []

    for component in components:
        if component.category in by_category:
            issues.append(
                _issue(
                    "error",
                    "DUPLICATE_CATEGORY",
                    f"More than one {component.category.value} component was selected.",
                    component.category.value,
                )
            )
            continue
        if component.category not in BUILDER_CATEGORIES:
            issues.append(
                _issue(
                    "error",
                    "UNSUPPORTED_CATEGORY",
                    f"{component.category.value} products cannot be used in a PC build.",
                    component.category.value,
                )
            )
            continue
        by_category[component.category] = component

    cpu = by_category.get(ProductCategory.CPU)
    missing = [
        category
        for category in REQUIRED_CATEGORIES
        if category not in by_category
        and not (
            category == ProductCategory.GPU
            and cpu is not None
            and has_integrated_graphics(cpu)
        )
    ]
    for category in missing:
        issues.append(
            _issue(
                "warning",
                "MISSING_COMPONENT",
                f"A {category.value} component is required to complete the build.",
                category.value,
            )
        )

    motherboard = by_category.get(ProductCategory.MOTHERBOARD)
    ram = by_category.get(ProductCategory.RAM)
    gpu = by_category.get(ProductCategory.GPU)
    case = by_category.get(ProductCategory.CASE)
    cooler = by_category.get(ProductCategory.COOLER)
    psu = by_category.get(ProductCategory.PSU)
    storage = by_category.get(ProductCategory.STORAGE)

    cpu_socket = _socket(_spec(cpu, "socket", "cpu_socket")) if cpu else None
    board_socket = (
        _socket(_spec(motherboard, "socket", "cpu_socket", "socket_type")) if motherboard else None
    )
    if cpu and motherboard:
        if cpu_socket and board_socket:
            if cpu_socket != board_socket:
                issues.append(
                    _issue(
                        "error",
                        "CPU_SOCKET_MISMATCH",
                        f"CPU socket {cpu_socket} does not fit motherboard socket {board_socket}.",
                        "cpu",
                        "motherboard",
                    )
                )
        else:
            issues.append(
                _issue(
                    "warning",
                    "CPU_SOCKET_UNKNOWN",
                    "CPU or motherboard socket is missing, so the fit was not verified.",
                    "cpu",
                    "motherboard",
                )
            )

    board_memory = (
        _memory_types(_spec(motherboard, "memory", "memory_type", "ram_type"))
        if motherboard
        else set()
    )
    cpu_memory = _memory_types(_spec(cpu, "memory", "memory_type", "ram_type")) if cpu else set()
    ram_memory = (
        _memory_types(_spec(ram, "type", "memory_type", "ddr", "ram_type")) if ram else set()
    )
    if board_memory and ram_memory and board_memory.isdisjoint(ram_memory):
        issues.append(
            _issue(
                "error",
                "RAM_TYPE_MISMATCH",
                f"RAM type {', '.join(sorted(ram_memory))} does not fit motherboard "
                f"memory {', '.join(sorted(board_memory))}.",
                "motherboard",
                "ram",
            )
        )
    if board_memory and cpu_memory and board_memory.isdisjoint(cpu_memory):
        issues.append(
            _issue(
                "error",
                "CPU_MEMORY_MISMATCH",
                f"CPU memory {', '.join(sorted(cpu_memory))} does not fit motherboard "
                f"memory {', '.join(sorted(board_memory))}.",
                "cpu",
                "motherboard",
            )
        )
    if ram and not ram_memory:
        issues.append(
            _issue(
                "warning",
                "RAM_TYPE_UNKNOWN",
                "RAM type is missing, so the motherboard memory fit was not verified.",
                "ram",
            )
        )

    board_form_factor = _motherboard_form_factor(motherboard) if motherboard else None
    if motherboard and case:
        if board_form_factor is None:
            issues.append(
                _issue(
                    "warning",
                    "MOTHERBOARD_FORM_FACTOR_UNKNOWN",
                    "Motherboard form factor is missing, so the case fit was not verified.",
                    "motherboard",
                    "case",
                )
            )
        else:
            supported = _form_factor_list(
                _spec(case, "supported_form_factors", "form_factors", "motherboard_form_factors")
            )
            if supported:
                fits: bool | None = board_form_factor in supported
            else:
                case_form_factor = _case_form_factor(case)
                fits = (
                    None
                    if case_form_factor is None
                    else _FORM_FACTOR_RANK[case_form_factor] >= _FORM_FACTOR_RANK[board_form_factor]
                )
            if fits is False:
                issues.append(
                    _issue(
                        "error",
                        "CASE_FORM_FACTOR_MISMATCH",
                        f"{board_form_factor} motherboard does not fit the selected case.",
                        "case",
                        "motherboard",
                    )
                )
            elif fits is None:
                issues.append(
                    _issue(
                        "warning",
                        "CASE_FORM_FACTOR_UNKNOWN",
                        "Case form-factor support is missing, so the motherboard fit was "
                        "not verified.",
                        "case",
                        "motherboard",
                    )
                )

    if gpu and case:
        gpu_length = _int(_spec(gpu, "length_mm", "length", "card_length_mm"))
        max_gpu = _int(_spec(case, "max_gpu_mm", "gpu_max_length_mm", "max_gpu_length_mm"))
        if gpu_length is not None and max_gpu is not None and gpu_length > max_gpu:
            issues.append(
                _issue(
                    "error",
                    "GPU_TOO_LONG",
                    f"GPU length {gpu_length} mm exceeds case clearance {max_gpu} mm.",
                    "case",
                    "gpu",
                )
            )

    if cooler:
        cooler_sockets = _socket_list(_spec(cooler, "sockets", "socket", "cpu_sockets"))
        if cpu and cpu_socket:
            if cooler_sockets and cpu_socket not in cooler_sockets:
                issues.append(
                    _issue(
                        "error",
                        "COOLER_SOCKET_MISMATCH",
                        f"Cooler does not list support for CPU socket {cpu_socket}.",
                        "cooler",
                        "cpu",
                    )
                )
            elif not cooler_sockets:
                issues.append(
                    _issue(
                        "warning",
                        "COOLER_SOCKET_UNKNOWN",
                        "Cooler socket support is missing, so CPU compatibility was not verified.",
                        "cooler",
                        "cpu",
                    )
                )

        if case:
            cooler_height = _int(_spec(cooler, "height_mm", "height", "cooler_height_mm"))
            max_cooler = _int(_spec(case, "max_cooler_mm", "cooler_max_height_mm"))
            if cooler_height is not None and max_cooler is not None and cooler_height > max_cooler:
                issues.append(
                    _issue(
                        "error",
                        "COOLER_TOO_TALL",
                        f"Cooler height {cooler_height} mm exceeds case clearance {max_cooler} mm.",
                        "case",
                        "cooler",
                    )
                )

        if cpu:
            cooler_tdp = _int(_spec(cooler, "tdp_rating", "tdp", "max_tdp"))
            cpu_tdp = _int(_spec(cpu, "tdp", "power_draw_w", "wattage", "power_draw", "power"))
            if cooler_tdp is not None and cpu_tdp is not None and cooler_tdp < cpu_tdp:
                issues.append(
                    _issue(
                        "error",
                        "COOLER_UNDERSIZED",
                        f"Cooler is rated for {cooler_tdp} W but the CPU is rated for {cpu_tdp} W.",
                        "cooler",
                        "cpu",
                    )
                )

    cpu_tdp = (
        _int(_spec(cpu, "tdp", "power_draw_w", "wattage", "power_draw", "power"))
        if cpu
        else None
    )
    gpu_tdp = (
        _int(_spec(gpu, "tdp", "power_draw_w", "wattage", "power_draw", "power"))
        if gpu
        else None
    )
    gpu_reference_tdp = _int(_spec(gpu, "tdp_reference_w")) if gpu else None
    minimum_gpu_psu = _int(_spec(gpu, "minimum_psu_w")) if gpu else None
    if gpu_tdp is None and gpu_reference_tdp is not None:
        gpu_tdp = gpu_reference_tdp
    other_power_defaults = {
        ProductCategory.MOTHERBOARD: 45,
        ProductCategory.RAM: 10,
        ProductCategory.COOLER: 10,
        ProductCategory.STORAGE: 8,
        ProductCategory.CASE: 0,
    }
    other_component_power = 0
    for category, component in by_category.items():
        if category in {ProductCategory.CPU, ProductCategory.GPU, ProductCategory.PSU}:
            continue
        component_power = _int(
            _spec(
                component,
                "tdp",
                "power_draw_w",
                "wattage",
                "power_draw",
                "power",
                "tdp_reference_w",
            )
        )
        other_component_power += (
            component_power
            if component_power is not None
            else other_power_defaults.get(category, 0)
        )

    estimated_load = None
    recommended_psu = minimum_gpu_psu
    if cpu and (gpu or has_integrated_graphics(cpu)):
        if cpu_tdp is not None and gpu_tdp is not None:
            estimated_load = cpu_tdp + gpu_tdp + 75 + other_component_power
            calculated_psu = max(
                300,
                math.ceil(estimated_load * _PSU_HEADROOM / _PSU_ROUNDING_W) * _PSU_ROUNDING_W,
            )
            recommended_psu = max(calculated_psu, minimum_gpu_psu or 0)
        elif cpu_tdp is not None and gpu is None:
            estimated_load = cpu_tdp + 75 + other_component_power
            recommended_psu = max(
                300,
                math.ceil(estimated_load * _PSU_HEADROOM / _PSU_ROUNDING_W) * _PSU_ROUNDING_W,
            )
        else:
            issues.append(
                _issue(
                    "warning",
                    "POWER_ESTIMATE_INCOMPLETE",
                    "CPU or GPU power draw is missing, so PSU headroom was not verified.",
                    "cpu",
                    "gpu",
                )
            )

    if psu:
        psu_wattage = _int(_spec(psu, "wattage", "power_w", "watts", "watt"))
        if psu_wattage is None:
            issues.append(
                _issue(
                    "warning",
                    "PSU_WATTAGE_UNKNOWN",
                    "PSU wattage is missing, so power headroom was not verified.",
                    "psu",
                )
            )
        elif recommended_psu is not None and psu_wattage < recommended_psu:
            issues.append(
                _issue(
                    "error",
                    "PSU_UNDERSIZED",
                    f"PSU is {psu_wattage} W but this build needs at least "
                    f"{recommended_psu} W of recommended headroom.",
                    "psu",
                )
            )

    if gpu and psu:
        required_connectors = _power_connector_counts(
            _spec(
                gpu,
                "required_power_connectors",
                "gpu_power_connectors",
                "power_connectors",
            )
        )
        available_connectors = _power_connector_counts(
            _spec(
                psu,
                "available_pcie_connectors",
                "pcie_connectors",
                "gpu_connectors",
            )
        )
        if (
            required_connectors
            and available_connectors
            and any(
                available_connectors.get(connector, 0) < count
                for connector, count in required_connectors.items()
            )
        ):
            issues.append(
                _issue(
                    "error",
                    "PSU_CONNECTOR_MISMATCH",
                    "The PSU does not provide the GPU power connectors required.",
                    "gpu",
                    "psu",
                )
            )

    if storage and motherboard:
        interface = _storage_interface(
            _spec(storage, "interface", "bus", "connection", "storage_interface")
        )
        m2_slots = _int(_spec(motherboard, "m2_slots", "m2_slot_count", "m2"))
        sata_ports = _int(_spec(motherboard, "sata_ports", "sata_port_count", "sata"))
        if interface == "NVME" and m2_slots is not None and m2_slots <= 0:
            issues.append(
                _issue(
                    "error",
                    "STORAGE_NO_M2",
                    "NVMe storage needs an M.2 slot, but the motherboard has none.",
                    "motherboard",
                    "storage",
                )
            )
        if interface == "SATA" and sata_ports is not None and sata_ports <= 0:
            issues.append(
                _issue(
                    "error",
                    "STORAGE_NO_SATA",
                    "SATA storage needs a SATA port, but the motherboard has none.",
                    "motherboard",
                    "storage",
                )
            )

    if cpu and cooler is None and cpu_tdp is not None and cpu_tdp > 125:
        issues.append(
            _issue(
                "warning",
                "MISSING_COOLER",
                "A high-power CPU is selected without an aftermarket cooler. Confirm the "
                "retail cooler is included.",
                "cooler",
                "cpu",
            )
        )

    sorted_issues = _sorted_issues(issues)
    return CompatibilityReport(
        compatible=not any(issue.severity == "error" for issue in sorted_issues),
        complete=not missing,
        issues=sorted_issues,
        estimated_load_w=estimated_load,
        recommended_psu_w=recommended_psu,
    )


def has_partial_conflict(components: Sequence[ComponentLike]) -> bool:
    """Return whether a partial build already has a hard conflict."""
    report = evaluate_build(components)
    return any(issue.severity == "error" for issue in report.issues)
