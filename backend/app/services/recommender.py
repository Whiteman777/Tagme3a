"""Deterministic laptop recommendation scoring.

Every signal comes from curated ``Product.specs`` or from explicit model tokens
in the canonical product name. The CPU/GPU tables and use-case weights are
curated, versioned data; no AI model ranks or explains a laptop. Sparse rows are
reported as warnings and excluded when too little of the score is observable.
"""

from __future__ import annotations

import math
import re
import statistics
from collections.abc import Sequence
from dataclasses import dataclass
from decimal import Decimal
from typing import Any, Protocol

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.catalog import Offer, Product, ProductCategory
from app.schemas.builder import BuildGpuPreference
from app.schemas.laptop import (
    BudgetTier,
    LaptopPriority,
    LaptopRecommendation,
    LaptopScreenSize,
    LaptopUseCase,
    ScoreDimension,
)
from app.services.pricing import rank_offers

SCORING_VERSION = "laptop-scoring-1"
MIN_COVERAGE = 0.40
MAX_NEAR_BUDGET_RATIO = Decimal("0.20")

_USE_CASE_LABELS: dict[LaptopUseCase, str] = {
    LaptopUseCase.GAMING: "gaming",
    LaptopUseCase.ENGINEERING: "engineering",
    LaptopUseCase.EDITING: "editing",
    LaptopUseCase.THREE_D: "3D",
    LaptopUseCase.STUDENT: "student",
}

_DIMENSION_LABELS: dict[str, str] = {
    "cpu": "Processor",
    "gpu": "Graphics",
    "ram": "Memory",
    "storage": "Storage",
    "display": "Display",
    "portability": "Portability",
    "battery": "Battery",
}

# Each row sums to 1.0. Weights are curated per use case and never learned.
USE_CASE_WEIGHTS: dict[LaptopUseCase, dict[str, float]] = {
    LaptopUseCase.GAMING: {
        "gpu": 0.40,
        "cpu": 0.20,
        "ram": 0.10,
        "storage": 0.05,
        "display": 0.19,
        "portability": 0.03,
        "battery": 0.03,
    },
    LaptopUseCase.ENGINEERING: {
        "cpu": 0.26,
        "gpu": 0.12,
        "ram": 0.20,
        "storage": 0.20,
        "display": 0.10,
        "portability": 0.06,
        "battery": 0.06,
    },
    LaptopUseCase.EDITING: {
        "cpu": 0.24,
        "gpu": 0.14,
        "ram": 0.16,
        "storage": 0.22,
        "display": 0.17,
        "portability": 0.04,
        "battery": 0.03,
    },
    LaptopUseCase.THREE_D: {
        "cpu": 0.22,
        "gpu": 0.35,
        "ram": 0.18,
        "storage": 0.10,
        "display": 0.09,
        "portability": 0.03,
        "battery": 0.03,
    },
    LaptopUseCase.STUDENT: {
        "cpu": 0.18,
        "gpu": 0.08,
        "ram": 0.12,
        "storage": 0.18,
        "display": 0.10,
        "portability": 0.16,
        "battery": 0.18,
    },
}

# Budget tiers are upper bounds in EGP, checked in order.
_BUDGET_CEILINGS: tuple[tuple[Decimal, BudgetTier], ...] = (
    (Decimal("25000"), BudgetTier.ENTRY),
    (Decimal("50000"), BudgetTier.MID),
    (Decimal("85000"), BudgetTier.PREMIUM),
)

# Curated graphics tier table (0-100). Longest patterns are matched first so
# "RTX 5070 TI" wins over "RTX 5070".
_GPU_TIERS: tuple[tuple[str, float], ...] = (
    ("RTX 5090", 100),
    ("RTX 5080", 94),
    ("RTX 5070 TI", 88),
    ("RTX 5070", 82),
    ("RTX 5060", 70),
    ("RTX 5050", 58),
    ("RTX 4090", 98),
    ("RTX 4080 SUPER", 94),
    ("RTX 4080", 92),
    ("RTX 4070 TI SUPER", 90),
    ("RTX 4070 TI", 87),
    ("RTX 4070 SUPER", 85),
    ("RTX 4070", 82),
    ("RTX 4060 TI", 76),
    ("RTX 4060", 72),
    ("RTX 4050", 60),
    ("RTX 3080 TI", 82),
    ("RTX 3080", 78),
    ("RTX 3070 TI", 74),
    ("RTX 3070", 72),
    ("RTX 3060", 62),
    ("RTX 3050 TI", 50),
    ("RTX 3050", 46),
    ("RTX 2080", 64),
    ("RTX 2070", 58),
    ("RTX 2060", 50),
    ("RTX 2050", 36),
    ("RX 7900", 90),
    ("RX 7800", 82),
    ("RX 7700", 72),
    ("RX 7600", 64),
    ("RX 6600", 54),
    ("RX 6500M", 36),
    ("ARC A770", 64),
    ("ARC A750", 60),
    ("ARC A580", 50),
    ("RADEON 890M", 52),
    ("RADEON 880M", 48),
    ("RADEON 780M", 46),
    ("RADEON 760M", 38),
    ("RADEON 680M", 40),
    ("RADEON 660M", 32),
    ("IRIS XE", 26),
    ("INTEL UHD", 14),
    ("RADEON GRAPHICS", 20),
)

_CPU_NAME_RE = re.compile(
    r"(?:AMD\s+)?Ryzen\s+[3579]\s+[A-Z0-9-]+"
    r"|(?:Intel\s+)?Core\s+Ultra\s+[3579]\s+[A-Z0-9-]+"
    r"|(?:Intel\s+)?Core\s+I[3579][- ]?[A-Z0-9]+"
    r"|Apple\s+M\d(?:\s+(?:Pro|Max))?",
    re.IGNORECASE,
)
_UNIT_RE = re.compile(r"(\d+(?:\.\d+)?)\s*(TB|GB)\b", re.IGNORECASE)
_REFRESH_RE = re.compile(r"(\d{2,3})\s*HZ\b", re.IGNORECASE)
_WEIGHT_RE = re.compile(r"(\d+(?:\.\d+)?)\s*(KG|G)\b", re.IGNORECASE)
_BATTERY_RE = re.compile(r"(\d{2,3})\s*WH\b", re.IGNORECASE)


class LaptopLike(Protocol):
    """Subset of a catalog product used by the recommender."""

    id: int
    slug: str
    category: ProductCategory
    brand: str
    model: str
    name: str
    name_ar: str | None
    image_url: str | None
    specs: dict[str, Any]


@dataclass(frozen=True)
class LaptopCandidate:
    product: LaptopLike
    price_egp: Decimal
    merchant_key: str | None = None
    offer_url: str | None = None


@dataclass(frozen=True)
class LaptopProfile:
    score: float
    coverage: float
    breakdown: tuple[ScoreDimension, ...]
    reasons: tuple[str, ...]
    warnings: tuple[str, ...]


@dataclass(frozen=True)
class LaptopRecommendResult:
    recommendations: tuple[LaptopRecommendation, ...]
    total_candidates: int
    insufficient_data: int
    unpriced_candidates: int = 0
    lower_budget_egp: Decimal | None = None
    upper_budget_egp: Decimal | None = None
    minimum_budget_egp: Decimal | None = None


@dataclass(frozen=True)
class _Signal:
    raw: str | None
    normalized: float | None
    source: str


def budget_tier(budget_egp: Decimal) -> BudgetTier:
    for ceiling, tier in _BUDGET_CEILINGS:
        if budget_egp <= ceiling:
            return tier
    return BudgetTier.ENTHUSIAST


def _specs(product: LaptopLike) -> dict[str, Any]:
    raw = getattr(product, "specs", None) or {}
    return {str(key).casefold(): value for key, value in raw.items()}


def _spec(specs: dict[str, Any], *names: str) -> Any:
    for name in names:
        value = specs.get(name.casefold())
        if value not in (None, "", [], {}):
            return value
    return None


def _num(value: Any) -> float | None:
    if value is None or isinstance(value, bool):
        return None
    if isinstance(value, (int, float)):
        return float(value)
    match = re.search(r"-?\d+(?:\.\d+)?", str(value))
    return float(match.group()) if match else None


def _compact(value: Any) -> str:
    return re.sub(r"[^A-Z0-9]", "", str(value).upper())


_GPU_PATTERNS = sorted(
    _GPU_TIERS,
    key=lambda item: len(_compact(item[0])),
    reverse=True,
)
_INTEGRATED_GPU_LABELS = (
    "RADEON GRAPHICS",
    "RADEON 890M",
    "RADEON 880M",
    "RADEON 780M",
    "RADEON 760M",
    "RADEON 680M",
    "RADEON 660M",
    "IRIS XE",
    "INTEL UHD",
)


def _gpu_tier(value: Any) -> tuple[str | None, float | None]:
    compact = _compact(value)
    for pattern, tier in _GPU_PATTERNS:
        if _compact(pattern) in compact:
            return pattern, tier
    return None, None


def _is_integrated_gpu(value: str | None) -> bool:
    compact = _compact(value or "")
    return any(_compact(label) in compact for label in _INTEGRATED_GPU_LABELS)


def _cpu_tier(value: Any) -> tuple[str | None, float | None]:
    text = str(value).upper()
    compact = _compact(text)

    if "SNAPDRAGON X ELITE" in text:
        return "Snapdragon X Elite", 72
    if "SNAPDRAGON X PLUS" in text:
        return "Snapdragon X Plus", 58

    apple = re.search(r"\bM([1-4])\b(\s+(PRO|MAX))?", text)
    if apple:
        generation, _, tier = apple.groups()
        base = {1: 62.0, 2: 72.0, 3: 84.0, 4: 94.0}[int(generation)]
        label = f"Apple M{generation}{' ' + tier.title() if tier else ''}"
        if tier == "PRO":
            base += 2
        elif tier == "MAX":
            base += 5
        return label, min(100.0, base)

    if re.search(r"(?<![A-Z0-9])(?:RYZEN\s*9|CORE\s*ULTRA\s*9|CORE\s*I9|I9)(?![A-Z0-9])", text):
        base, label = 90.0, "flagship CPU"
    elif re.search(r"(?<![A-Z0-9])(?:RYZEN\s*7|CORE\s*ULTRA\s*7|CORE\s*I7|I7)(?![A-Z0-9])", text):
        base, label = 78.0, "performance CPU"
    elif re.search(r"(?<![A-Z0-9])(?:RYZEN\s*5|CORE\s*ULTRA\s*5|CORE\s*I5|I5)(?![A-Z0-9])", text):
        base, label = 64.0, "mainstream CPU"
    elif re.search(r"(?<![A-Z0-9])(?:RYZEN\s*3|CORE\s*ULTRA\s*3|CORE\s*I3|I3)(?![A-Z0-9])", text):
        base, label = 46.0, "entry CPU"
    elif re.search(r"(?:CELERON|PENTIUM|ATHLON|N100|N200|N305)", compact):
        return "low-power CPU", 28.0
    else:
        return None, None

    suffix = re.search(r"\d\s*(HX|HK|HS|H|U|V)\b", text)
    if suffix:
        if suffix.group(1) in ("HX", "HK"):
            base += 6
        elif suffix.group(1) in ("H", "HS"):
            base += 3
        else:
            base -= 4
    return label, max(0.0, min(100.0, base))


def _cpu_name_token(name: str) -> str | None:
    match = _CPU_NAME_RE.search(name)
    return match.group(0) if match else None


def _unit_gb(value: Any) -> float | None:
    match = _UNIT_RE.search(str(value))
    if not match:
        return None
    number = float(match.group(1))
    return number * 1024 if match.group(2).upper() == "TB" else number


def _format_gb(gb: float) -> str:
    if gb >= 1024 and math.isclose(gb % 1024, 0.0):
        return f"{gb / 1024:.0f} TB"
    return f"{gb:.0f} GB"


def _ram(specs: dict[str, Any], name: str) -> _Signal:
    explicit = _spec(specs, "ram_gb", "memory_gb", "ram_capacity_gb")
    if explicit is not None and (gb := _num(explicit)) is not None:
        return _Signal(f"{gb:.0f} GB", min(1.0, gb / 32), "specs")

    raw = _spec(specs, "ram", "memory")
    if raw is not None:
        if isinstance(raw, (int, float)) and not isinstance(raw, bool):
            gb = float(raw)
        else:
            gb = _unit_gb(raw)
        if gb is not None:
            text = str(raw).upper()
            if "DDR" in text or gb <= 128:
                return _Signal(_format_gb(gb), min(1.0, gb / 32), "specs")

    match = re.search(r"(\d{1,3})\s*GB\s*(?:DDR\d?|RAM)", name, re.IGNORECASE)
    if not match:
        match = re.search(r"(?:DDR\d?\s*|RAM\s*)(\d{1,3})\s*GB", name, re.IGNORECASE)
    if match:
        gb = float(match.group(1))
        return _Signal(f"{gb:.0f} GB", min(1.0, gb / 32), "name")
    return _Signal(None, None, "missing")


def _storage(specs: dict[str, Any], name: str) -> _Signal:
    explicit = _spec(specs, "storage_gb", "ssd_gb", "storage_capacity_gb")
    if explicit is not None and (gb := _num(explicit)) is not None:
        return _Signal(_format_gb(gb), min(1.0, gb / 1024), "specs")

    raw = _spec(specs, "storage", "ssd", "drive")
    if raw is not None:
        if isinstance(raw, (int, float)) and not isinstance(raw, bool):
            gb = float(raw)
        else:
            gb = _unit_gb(raw)
        if gb is not None:
            return _Signal(_format_gb(gb), min(1.0, gb / 1024), "specs")

    # The broad catalog sometimes files the SSD capacity under "ram".
    loose = _spec(specs, "ram")
    if loose is not None and (gb := _unit_gb(loose)) is not None and gb > 128:
        return _Signal(_format_gb(gb), min(1.0, gb / 1024), "specs")

    sizes = [
        (float(number), unit.upper())
        for number, unit in _UNIT_RE.findall(name)
        if float(number) > 0
    ]
    terabytes = [number for number, unit in sizes if unit == "TB"]
    if terabytes:
        gb = max(terabytes) * 1024
        return _Signal(_format_gb(gb), min(1.0, gb / 1024), "name")
    gigabytes = [number for number, unit in sizes if unit == "GB" and number >= 256]
    if gigabytes:
        gb = max(gigabytes)
        return _Signal(_format_gb(gb), min(1.0, gb / 1024), "name")
    return _Signal(None, None, "missing")


def _refresh_score(hz: float) -> float:
    if hz >= 240:
        return 0.95
    if hz >= 165:
        return 0.90
    if hz >= 144:
        return 0.80
    if hz >= 120:
        return 0.70
    if hz >= 90:
        return 0.60
    return 0.45


def _resolution_score(text: str) -> float | None:
    upper = text.upper()
    if any(token in upper for token in ("4K", "UHD", "2160")):
        return 1.0
    if any(token in upper for token in ("QHD", "WQHD", "2K", "1440")):
        return 0.80
    if any(token in upper for token in ("FHD", "1080")):
        return 0.55
    if re.search(r"(?<![A-Z])HD(?![A-Z])", upper):
        return 0.35
    return None


def _display(specs: dict[str, Any], name: str) -> _Signal:
    raw = _spec(specs, "screen", "display", "panel")
    source = "specs" if raw is not None else "name"
    text = str(raw) if raw is not None else name

    refresh = _REFRESH_RE.search(text)
    hz = float(refresh.group(1)) if refresh else None
    if hz is not None and not 60 <= hz <= 480:
        hz = None
    resolution = _resolution_score(text)

    parts: list[str] = []
    scores: list[float] = []
    if hz is not None:
        parts.append(f"{hz:.0f} Hz")
        scores.append(_refresh_score(hz))
    if resolution is not None:
        scores.append(resolution)
    if not scores:
        return _Signal(None, None, "missing")

    if "FHD" in text.upper() or "1080" in text:
        parts.append("FHD")
    elif any(token in text.upper() for token in ("QHD", "WQHD", "2K", "1440")):
        parts.append("QHD")
    elif any(token in text.upper() for token in ("4K", "UHD", "2160")):
        parts.append("4K")

    return _Signal(" ".join(parts) if parts else text, sum(scores) / len(scores), source)


def _portability(specs: dict[str, Any], name: str) -> _Signal:
    raw = _spec(specs, "weight_kg", "weight")
    source = "specs" if raw is not None else "name"
    kg: float | None = None

    if raw is not None:
        match = _WEIGHT_RE.search(str(raw))
        if match:
            kg = float(match.group(1))
            if match.group(2).upper() == "G":
                kg /= 1000
        elif (number := _num(raw)) is not None and number < 10:
            kg = number
    else:
        match = _WEIGHT_RE.search(name)
        if match:
            kg = float(match.group(1))
            if match.group(2).upper() == "G":
                kg /= 1000

    if kg is None or not 0.5 <= kg <= 5.0:
        return _Signal(None, None, "missing")
    normalized = max(0.0, min(1.0, (3.0 - kg) / 2.0))
    return _Signal(f"{kg:.2f} kg", normalized, source)


def _battery(specs: dict[str, Any], name: str) -> _Signal:
    raw = _spec(specs, "battery_wh", "battery", "battery_capacity_wh")
    source = "specs" if raw is not None else "name"
    watt_hours: float | None = None

    if raw is not None:
        match = _BATTERY_RE.search(str(raw))
        if match:
            watt_hours = float(match.group(1))
        elif (number := _num(raw)) is not None and 20 <= number <= 200:
            watt_hours = number
    else:
        match = _BATTERY_RE.search(name)
        if match:
            watt_hours = float(match.group(1))

    if watt_hours is None:
        return _Signal(None, None, "missing")
    normalized = max(0.0, min(1.0, (watt_hours - 40) / 60))
    return _Signal(f"{watt_hours:.0f} Wh", normalized, source)


def _signals(product: LaptopLike) -> dict[str, _Signal]:
    specs = _specs(product)
    name = product.name or ""

    cpu_raw = _spec(specs, "cpu", "processor", "cpu_model")
    if cpu_raw is None:
        cpu_raw = _cpu_name_token(name)
    if cpu_raw is None:
        cpu = _Signal(None, None, "missing")
    else:
        _label, tier = _cpu_tier(cpu_raw)
        cpu = _Signal(
            str(cpu_raw),
            None if tier is None else tier / 100,
            "name" if _spec(specs, "cpu", "processor", "cpu_model") is None else "specs",
        )

    gpu_raw = _spec(specs, "gpu", "graphics", "gpu_model")
    gpu_source = "specs"
    if gpu_raw is None:
        for pattern, _tier in _GPU_PATTERNS:
            if _compact(pattern) in _compact(name):
                gpu_raw = pattern
                gpu_source = "name"
                break
    if gpu_raw is None:
        gpu = _Signal(None, None, "missing")
    else:
        label, tier = _gpu_tier(gpu_raw)
        gpu = _Signal(
            label or str(gpu_raw),
            None if tier is None else tier / 100,
            gpu_source,
        )

    return {
        "cpu": cpu,
        "gpu": gpu,
        "ram": _ram(specs, name),
        "storage": _storage(specs, name),
        "display": _display(specs, name),
        "portability": _portability(specs, name),
        "battery": _battery(specs, name),
    }


def _reason(key: str, signal: _Signal, use_case: LaptopUseCase) -> str:
    label = _USE_CASE_LABELS[use_case]
    raw = signal.raw or ""
    if key == "gpu":
        return f"{raw} graphics carries the heaviest weight for {label} workloads."
    if key == "cpu":
        return f"{raw} gives this laptop the processing headroom {label} work needs."
    if key == "ram":
        return f"{raw} of memory covers {label} multitasking."
    if key == "storage":
        return f"{raw} of storage leaves room for large files and projects."
    if key == "display":
        return f"{raw} display suits {label} workloads."
    if key == "portability":
        return f"{raw} keeps the laptop easy to carry."
    return f"{raw} battery supports longer unplugged sessions."


def score_laptop(
    product: LaptopLike,
    use_case: LaptopUseCase,
    priority: LaptopPriority = LaptopPriority.BALANCED,
) -> LaptopProfile:
    """Score one laptop with fixed weights; unknown specs are not guessed."""
    weights = dict(USE_CASE_WEIGHTS[use_case])
    if priority == LaptopPriority.MAXIMUM_PERFORMANCE:
        weights["cpu"] *= 1.5
        weights["gpu"] *= 1.5
    elif priority == LaptopPriority.PORTABILITY:
        weights["portability"] *= 3
    elif priority == LaptopPriority.BATTERY_LIFE:
        weights["battery"] *= 3
    signals = _signals(product)

    breakdown: list[ScoreDimension] = []
    present_weight = 0.0
    for key, weight in weights.items():
        signal = signals[key]
        if signal.normalized is not None:
            present_weight += weight
        breakdown.append(
            ScoreDimension(
                key=key,
                label=_DIMENSION_LABELS[key],
                raw=signal.raw,
                source=signal.source,
                normalized=None if signal.normalized is None else round(signal.normalized, 4),
                weight=weight,
            )
        )

    total_weight = sum(weights.values())
    coverage = present_weight / total_weight if total_weight else 0.0
    score = 0.0
    for dimension in breakdown:
        if dimension.normalized is None or present_weight == 0:
            continue
        dimension.effective_weight = round(dimension.weight / present_weight, 4)
        dimension.contribution = round(dimension.effective_weight * dimension.normalized * 100, 2)
        score += dimension.contribution
    score = round(score, 2)

    warnings: list[str] = []
    for dimension in breakdown:
        if dimension.normalized is not None or dimension.weight < 0.08:
            continue
        if dimension.raw is None:
            warnings.append(
                f"{dimension.label} is missing from the curated specs; that signal is not scored."
            )
        else:
            warnings.append(
                f"{dimension.label} value '{dimension.raw}' is not in the curated "
                "scoring table; that signal is not scored."
            )
    if coverage < 0.80:
        warnings.append(
            f"Spec coverage is {coverage:.0%}; enrich this SKU for a more confident score."
        )

    nested: list[tuple[float, ScoreDimension]] = []
    for dimension in breakdown:
        contribution = dimension.contribution
        if contribution is None:
            continue
        nested.append((-contribution, dimension))
    nested.sort(key=lambda pair: (pair[0], pair[1].key))
    ranked = [dimension for _, dimension in nested]
    reasons = [
        _reason(dimension.key, signals[dimension.key], use_case)
        for dimension in ranked[:3]
        if (dimension.normalized or 0) >= 0.35
    ]

    return LaptopProfile(
        score=score,
        coverage=round(coverage, 4),
        breakdown=tuple(breakdown),
        reasons=tuple(reasons),
        warnings=tuple(warnings),
    )


def _meets_laptop_preferences(
    candidate: LaptopCandidate,
    *,
    ram_gb: int | None,
    storage_gb: int | None,
    gpu_preference: BuildGpuPreference | None,
    screen_size: LaptopScreenSize | None,
    brand: str | None,
    local_warranty: bool,
    pickup_or_shipping: bool,
) -> bool:
    product = candidate.product
    specs = _specs(product)
    signals = _signals(product)
    if brand and product.brand.casefold() != brand.casefold():
        return False
    if ram_gb is not None:
        capacity = _unit_gb(signals["ram"].raw)
        if capacity is None or capacity != ram_gb:
            return False
    if storage_gb is not None:
        capacity = _unit_gb(signals["storage"].raw)
        if capacity is None or capacity != storage_gb:
            return False
    gpu = signals["gpu"].raw
    if gpu_preference == BuildGpuPreference.INTEGRATED and not _is_integrated_gpu(gpu):
        return False
    if gpu_preference == BuildGpuPreference.NVIDIA and not any(
        token in (gpu or "").casefold() for token in ("nvidia", "geforce", "rtx", "gtx")
    ):
        return False
    if gpu_preference == BuildGpuPreference.AMD and not any(
        token in (gpu or "").casefold() for token in ("amd", "radeon", "rx ")
    ):
        return False
    if screen_size is not None:
        raw_screen = _spec(specs, "screen", "display", "panel")
        screen_text = " ".join(
            part for part in (str(raw_screen or ""), product.name) if part
        )
        matches = re.findall(
            r"(?<!\d)(1[0-9](?:\.\d)?)(?!\d)\s*(?:inch(?:es)?|[\"″])?",
            screen_text,
            re.I,
        )
        sizes = [float(value) for value in matches if 10 <= float(value) <= 20]
        if not sizes:
            return False
        size = sizes[0]
        if screen_size == LaptopScreenSize.THIRTEEN_TO_FOURTEEN and not 13 <= size < 15:
            return False
        if screen_size == LaptopScreenSize.FIFTEEN_TO_SIXTEEN and not 15 <= size < 17:
            return False
        if screen_size == LaptopScreenSize.SEVENTEEN_PLUS and size < 17:
            return False
    if local_warranty:
        warranty = str(
            specs.get("warranty", specs.get("warranty_type", ""))
        ).casefold()
        if not (
            str(specs.get("local_warranty", "")).casefold() in {"true", "yes"}
            or str(specs.get("official_local_warranty", "")).casefold()
            in {"true", "yes"}
            or (
                "local" in warranty
                and ("official" in warranty or "authorized" in warranty)
            )
        ):
            return False
    if pickup_or_shipping:
        fulfillment = str(
            specs.get("fulfillment", specs.get("delivery_options", ""))
        ).casefold()
        if not (
            str(specs.get("pickup_available", "")).casefold() in {"true", "yes"}
            or str(specs.get("shipping_available", "")).casefold() in {"true", "yes"}
            or any(token in fulfillment for token in ("pickup", "shipping", "delivery"))
        ):
            return False
    return True


def _meets_priority_signal(candidate: LaptopCandidate, priority: LaptopPriority) -> bool:
    signals = _signals(candidate.product)
    required = {
        LaptopPriority.MAXIMUM_PERFORMANCE: ("cpu", "gpu"),
        LaptopPriority.PORTABILITY: ("portability",),
        LaptopPriority.BATTERY_LIFE: ("battery",),
    }.get(priority, ())
    return all(signals[key].normalized is not None for key in required)


def recommend_laptops_from_candidates(
    candidates: Sequence[LaptopCandidate],
    *,
    use_case: LaptopUseCase,
    budget_egp: Decimal,
    limit: int = 3,
    unpriced_candidates: int = 0,
    priority: LaptopPriority = LaptopPriority.BALANCED,
    ram_gb: int | None = None,
    storage_gb: int | None = None,
    gpu_preference: BuildGpuPreference | None = None,
    screen_size: LaptopScreenSize | None = None,
    brand: str | None = None,
    local_warranty: bool = False,
    pickup_or_shipping: bool = False,
) -> LaptopRecommendResult:
    """Rank priced candidates and disclose the nearest bounded over-budget option.

    Near-budget fallback is capped at 20% above the request and never relaxes
    freshness, stock, compatibility, minimum coverage, or selected-priority data.
    When in-budget picks exist, the nearest eligible near-budget option is added
    after the requested number of in-budget recommendations.
    """
    candidates = [
        candidate
        for candidate in candidates
        if _meets_laptop_preferences(
            candidate,
            ram_gb=ram_gb,
            storage_gb=storage_gb,
            gpu_preference=gpu_preference,
            screen_size=screen_size,
            brand=brand,
            local_warranty=local_warranty,
            pickup_or_shipping=pickup_or_shipping,
        )
    ]
    in_budget = [candidate for candidate in candidates if candidate.price_egp <= budget_egp]

    def score_candidates(
        rows: Sequence[LaptopCandidate],
    ) -> tuple[list[tuple[LaptopCandidate, LaptopProfile]], int]:
        ranked: list[tuple[LaptopCandidate, LaptopProfile]] = []
        insufficient = 0
        for candidate in rows:
            if not _meets_priority_signal(candidate, priority):
                insufficient += 1
                continue
            profile = score_laptop(candidate.product, use_case, priority)
            gpu_dimensions = [
                dimension for dimension in profile.breakdown if dimension.key == "gpu"
            ]
            has_discrete_gpu = any(
                dimension.normalized is not None and not _is_integrated_gpu(dimension.raw)
                for dimension in gpu_dimensions
            )
            if profile.coverage < MIN_COVERAGE or (
                use_case is LaptopUseCase.GAMING
                and gpu_preference != BuildGpuPreference.INTEGRATED
                and not has_discrete_gpu
            ):
                insufficient += 1
                continue
            ranked.append((candidate, profile))
        return ranked, insufficient

    all_scored, _ = score_candidates(candidates)
    scored = [
        (candidate, profile)
        for candidate, profile in all_scored
        if candidate.price_egp <= budget_egp
    ]
    has_in_budget = bool(scored)
    scored_ids = {candidate.product.id for candidate, _ in scored}
    insufficient = sum(
        1
        for candidate in in_budget
        if candidate.product.id not in scored_ids
    )
    selected_candidate_count = len(in_budget)
    if not scored:
        near_budget_limit = budget_egp * (Decimal("1") + MAX_NEAR_BUDGET_RATIO)
        near_budget = [
            candidate
            for candidate in candidates
            if budget_egp < candidate.price_egp <= near_budget_limit
        ]
        near_ids = {candidate.product.id for candidate in near_budget}
        scored = [
            (candidate, profile)
            for candidate, profile in all_scored
            if candidate.product.id in near_ids
        ]
        scored_ids = {candidate.product.id for candidate, _ in scored}
        insufficient += sum(
            1
            for candidate in near_budget
            if candidate.product.id not in scored_ids
        )
        selected_candidate_count += len(near_budget)

    if not scored:
        return LaptopRecommendResult(
            recommendations=(),
            total_candidates=selected_candidate_count,
            insufficient_data=insufficient,
            unpriced_candidates=unpriced_candidates,
            lower_budget_egp=max(
                (
                    candidate.price_egp
                    for candidate, _ in all_scored
                    if candidate.price_egp < budget_egp
                ),
                default=None,
            ),
            upper_budget_egp=min(
                (
                    candidate.price_egp
                    for candidate, _ in all_scored
                    if candidate.price_egp > budget_egp
                ),
                default=None,
            ),
            minimum_budget_egp=min(
                (candidate.price_egp for candidate, _ in all_scored),
                default=None,
            ),
        )

    median_price = statistics.median(float(candidate.price_egp) for candidate, _ in scored)
    scored.sort(
        key=lambda item: (
            -(
                item[1].score / max(float(item[0].price_egp), 1)
                if priority == LaptopPriority.BEST_VALUE
                else item[1].score
            ),
            max(Decimal("0"), item[0].price_egp - budget_egp),
            item[0].price_egp,
            item[0].product.id,
        )
    )

    selected = scored[: max(0, limit)]
    if has_in_budget and selected:
        near_budget_limit = budget_egp * (Decimal("1") + MAX_NEAR_BUDGET_RATIO)
        closest_over_budget = min(
            (item for item in all_scored if budget_egp < item[0].price_egp <= near_budget_limit),
            key=lambda item: (item[0].price_egp, -item[1].score),
            default=None,
        )
        if closest_over_budget is not None:
            selected.insert(1, closest_over_budget)
            selected_candidate_count += 1

    recommendations: list[LaptopRecommendation] = []
    for candidate, profile in selected:
        reasons = list(profile.reasons)
        if candidate.price_egp <= budget_egp:
            remaining = budget_egp - candidate.price_egp
            reasons.append(
                f"Fits the EGP {budget_egp:,.0f} budget with EGP {remaining:,.0f} to spare."
            )
        else:
            excess = candidate.price_egp - budget_egp
            reason = (
                f"A close alternative exceeds your requested budget by EGP {excess:,.0f}."
                if has_in_budget
                else (
                    "No eligible laptop fit the requested budget; this close alternative "
                    f"exceeds it by EGP {excess:,.0f}."
                )
            )
            reasons.append(reason)
        if median_price > 0 and float(candidate.price_egp) <= median_price * 0.90:
            discount = (1 - float(candidate.price_egp) / median_price) * 100
            reasons.append(
                f"Priced {discount:.0f}% below the median matching laptop in this result set."
            )

        recommendations.append(
            LaptopRecommendation(
                product_id=candidate.product.id,
                slug=candidate.product.slug,
                brand=candidate.product.brand,
                model=candidate.product.model,
                name=candidate.product.name,
                name_ar=candidate.product.name_ar,
                image_url=candidate.product.image_url,
                price_egp=candidate.price_egp,
                merchant_key=candidate.merchant_key,
                offer_url=candidate.offer_url,
                score=profile.score,
                spec_coverage=profile.coverage,
                reasons=reasons,
                warnings=list(profile.warnings),
                breakdown=list(profile.breakdown),
            )
        )

    return LaptopRecommendResult(
        recommendations=tuple(recommendations),
        total_candidates=selected_candidate_count,
        insufficient_data=insufficient,
        unpriced_candidates=unpriced_candidates,
        lower_budget_egp=max(
            (
                candidate.price_egp
                for candidate, _ in all_scored
                if candidate.price_egp < budget_egp
            ),
            default=None,
        ),
        upper_budget_egp=min(
            (
                candidate.price_egp
                for candidate, _ in all_scored
                if candidate.price_egp > budget_egp
            ),
            default=None,
        ),
        minimum_budget_egp=min(
            (candidate.price_egp for candidate, _ in all_scored),
            default=None,
        ),
    )


async def recommend_laptops(
    db: AsyncSession,
    *,
    use_case: LaptopUseCase,
    budget_egp: Decimal,
    limit: int = 3,
    priority: LaptopPriority = LaptopPriority.BALANCED,
    ram_gb: int | None = None,
    storage_gb: int | None = None,
    gpu_preference: BuildGpuPreference | None = None,
    screen_size: LaptopScreenSize | None = None,
    brand: str | None = None,
    local_warranty: bool = False,
    pickup_or_shipping: bool = False,
) -> LaptopRecommendResult:
    """Load active laptops, price them through the pricing gates, then rank."""
    stmt = (
        select(Product)
        .where(Product.is_active.is_(True), Product.category == ProductCategory.LAPTOP)
        .options(selectinload(Product.offers).selectinload(Offer.merchant))
    )
    products = list((await db.scalars(stmt)).all())

    candidates: list[LaptopCandidate] = []
    unpriced = 0
    for product in products:
        best, _ = rank_offers(
            list(product.offers), product_category=ProductCategory.LAPTOP
        )
        if best is None:
            unpriced += 1
            continue
        merchant = getattr(best, "merchant", None)
        candidates.append(
            LaptopCandidate(
                product=product,
                price_egp=best.price_egp,
                merchant_key=getattr(merchant, "key", None),
                offer_url=best.url,
            )
        )

    return recommend_laptops_from_candidates(
        candidates,
        use_case=use_case,
        budget_egp=budget_egp,
        limit=limit,
        unpriced_candidates=unpriced,
        priority=priority,
        ram_gb=ram_gb,
        storage_gb=storage_gb,
        gpu_preference=gpu_preference,
        screen_size=screen_size,
        brand=brand,
        local_warranty=local_warranty,
        pickup_or_shipping=pickup_or_shipping,
    )
