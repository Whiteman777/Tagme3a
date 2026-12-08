"""PC builder selection, pricing and deterministic budget optimization."""

from __future__ import annotations

import re
from collections import defaultdict
from collections.abc import Iterable, Sequence
from dataclasses import dataclass, replace
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.catalog import Offer, Product, ProductCategory
from app.schemas.builder import BuildGpuPreference, BuildPriority, BuildUseCase
from app.services.compatibility import (
    BUILDER_CATEGORIES,
    CATEGORY_ORDER,
    REQUIRED_CATEGORIES,
    BuildIssue,
    CompatibilityReport,
    ComponentLike,
    evaluate_build,
    has_integrated_graphics,
    has_partial_conflict,
)
from app.services.pricing import rank_offers

USE_CASE_WEIGHTS: dict[BuildUseCase, dict[ProductCategory, float]] = {
    BuildUseCase.GAMING: {
        ProductCategory.GPU: 0.45,
        ProductCategory.CPU: 0.25,
        ProductCategory.RAM: 0.10,
        ProductCategory.STORAGE: 0.05,
        ProductCategory.MOTHERBOARD: 0.05,
        ProductCategory.PSU: 0.05,
        ProductCategory.CASE: 0.03,
        ProductCategory.COOLER: 0.02,
    },
    BuildUseCase.ENGINEERING: {
        ProductCategory.CPU: 0.35,
        ProductCategory.RAM: 0.25,
        ProductCategory.STORAGE: 0.15,
        ProductCategory.GPU: 0.15,
        ProductCategory.MOTHERBOARD: 0.05,
        ProductCategory.PSU: 0.03,
        ProductCategory.CASE: 0.01,
        ProductCategory.COOLER: 0.01,
    },
    BuildUseCase.EDITING: {
        ProductCategory.CPU: 0.30,
        ProductCategory.GPU: 0.20,
        ProductCategory.RAM: 0.20,
        ProductCategory.STORAGE: 0.20,
        ProductCategory.MOTHERBOARD: 0.04,
        ProductCategory.PSU: 0.03,
        ProductCategory.CASE: 0.02,
        ProductCategory.COOLER: 0.01,
    },
    BuildUseCase.THREE_D: {
        ProductCategory.GPU: 0.35,
        ProductCategory.CPU: 0.25,
        ProductCategory.RAM: 0.20,
        ProductCategory.STORAGE: 0.10,
        ProductCategory.MOTHERBOARD: 0.04,
        ProductCategory.PSU: 0.03,
        ProductCategory.CASE: 0.02,
        ProductCategory.COOLER: 0.01,
    },
    BuildUseCase.STUDENT: {
        ProductCategory.CPU: 0.25,
        ProductCategory.RAM: 0.20,
        ProductCategory.STORAGE: 0.25,
        ProductCategory.GPU: 0.10,
        ProductCategory.MOTHERBOARD: 0.08,
        ProductCategory.PSU: 0.05,
        ProductCategory.CASE: 0.04,
        ProductCategory.COOLER: 0.03,
    },
}

_CANDIDATE_LIMIT = 12
_BEAM_WIDTH = 160


@dataclass(frozen=True)
class PricedComponent:
    product: ComponentLike
    price_egp: Decimal | None
    merchant_key: str | None = None
    offer_url: str | None = None


@dataclass(frozen=True)
class BuildResult:
    components: tuple[PricedComponent, ...]
    compatibility: CompatibilityReport
    total_egp: Decimal | None
    score: float = 0.0

    @property
    def compatible(self) -> bool:
        return self.compatibility.compatible


class BuilderSelectionError(ValueError):
    """The requested product ids cannot form a builder selection."""


def _best_priced_component(product: ComponentLike) -> PricedComponent:
    offers = list(getattr(product, "offers", None) or [])
    best, _ = rank_offers(offers, product_category=product.category)
    if best is None:
        return PricedComponent(product=product, price_egp=None)
    merchant = getattr(best, "merchant", None)
    return PricedComponent(
        product=product,
        price_egp=best.price_egp,
        merchant_key=getattr(merchant, "key", None),
        offer_url=getattr(best, "url", None),
    )


def _sorted_components(components: Iterable[PricedComponent]) -> tuple[PricedComponent, ...]:
    return tuple(
        sorted(
            components,
            key=lambda item: (CATEGORY_ORDER[item.product.category], item.product.id),
        )
    )


def _merge_issues(
    compatibility: CompatibilityReport, pricing_issues: Sequence[BuildIssue]
) -> CompatibilityReport:
    issues = tuple(
        sorted(
            (*compatibility.issues, *pricing_issues),
            key=lambda issue: (
                0 if issue.severity == "error" else 1,
                issue.code,
                issue.components,
                issue.message,
            ),
        )
    )
    return replace(compatibility, issues=issues)


def build_result(components: Sequence[PricedComponent]) -> BuildResult:
    ordered = _sorted_components(components)
    report = evaluate_build([item.product for item in ordered])
    pricing_issues: list[BuildIssue] = []
    for item in ordered:
        if item.price_egp is None:
            pricing_issues.append(
                BuildIssue(
                    severity="warning",
                    code="NO_ELIGIBLE_OFFER",
                    message=(
                        f"No fresh in-stock offer is available for {item.product.name}; "
                        "the total price is incomplete."
                    ),
                    components=(item.product.category.value,),
                )
            )
    report = _merge_issues(report, pricing_issues)
    total = (
        sum((item.price_egp for item in ordered if item.price_egp is not None), Decimal("0"))
        if ordered and all(item.price_egp is not None for item in ordered)
        else None
    )
    return BuildResult(components=ordered, compatibility=report, total_egp=total)


async def resolve_selection(db: AsyncSession, product_ids: Sequence[int]) -> list[PricedComponent]:
    """Load product ids and reject duplicate categories or unsupported products."""
    unique_ids = list(dict.fromkeys(product_ids))
    if not unique_ids:
        raise BuilderSelectionError("Select at least one component.")
    if len(unique_ids) != len(product_ids):
        raise BuilderSelectionError("The same product id cannot be selected twice.")

    stmt = (
        select(Product)
        .where(Product.id.in_(unique_ids), Product.is_active.is_(True))
        .options(selectinload(Product.offers).selectinload(Offer.merchant))
    )
    products = list((await db.scalars(stmt)).all())
    found = {product.id: product for product in products}
    missing = sorted(set(unique_ids) - set(found))
    if missing:
        raise BuilderSelectionError(
            f"Unknown or inactive product id(s): {', '.join(str(value) for value in missing)}"
        )

    components = [_best_priced_component(found[product_id]) for product_id in unique_ids]
    categories: set[ProductCategory] = set()
    for item in components:
        category = item.product.category
        if category not in BUILDER_CATEGORIES:
            raise BuilderSelectionError(
                f"{item.product.name} is a {category.value} product and cannot be used in a "
                "PC build."
            )
        if category in categories:
            raise BuilderSelectionError(f"Only one {category.value} component can be selected.")
        categories.add(category)
    return list(_sorted_components(components))


async def validate_selection(db: AsyncSession, product_ids: Sequence[int]) -> BuildResult:
    return build_result(await resolve_selection(db, product_ids))


def _num(value: Any) -> float | None:
    if value is None or isinstance(value, bool):
        return None
    if isinstance(value, (int, float)):
        return float(value)
    match = re.search(r"-?\d+(?:\.\d+)?", str(value))
    return float(match.group()) if match else None


def _capacity(value: Any) -> float:
    number = _num(value) or 0.0
    text = str(value).casefold() if value is not None else ""
    return number * 1024 if "tb" in text else number


def _product_capacity(product: ComponentLike, *keys: str) -> float | None:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    for key in keys:
        value = specs.get(key)
        if value not in (None, "", [], {}):
            return _capacity(value)
    match = re.search(r"(\d+(?:\.\d+)?)\s*(TB|GB)\b", product.name, re.IGNORECASE)
    if match is None:
        return None
    amount = float(match.group(1))
    return amount * 1024 if match.group(2).upper() == "TB" else amount


def _has_local_warranty(product: ComponentLike) -> bool:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    if str(specs.get("local_warranty", "")).casefold() in {"true", "yes"} or str(
        specs.get("official_local_warranty", "")
    ).casefold() in {"true", "yes"}:
        return True
    warranty = str(specs.get("warranty", "")).casefold()
    return "local" in warranty and ("official" in warranty or "authorized" in warranty)


def _has_pickup_or_shipping(product: ComponentLike) -> bool:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    if str(specs.get("pickup_available", "")).casefold() in {"true", "yes"} or str(
        specs.get("shipping_available", "")
    ).casefold() in {"true", "yes"}:
        return True
    fulfillment = str(specs.get("fulfillment", specs.get("delivery_options", ""))).casefold()
    return any(token in fulfillment for token in ("pickup", "shipping", "delivery"))


def _matches_gpu_preference(
    product: ComponentLike,
    preference: BuildGpuPreference | None,
) -> bool:
    if preference is None or preference == BuildGpuPreference.INTEGRATED:
        return True
    text = f"{product.brand} {product.model} {product.name}".casefold()
    if preference == BuildGpuPreference.NVIDIA:
        return any(token in text for token in ("nvidia", "geforce", "rtx", "gtx"))
    return any(token in text for token in ("amd", "radeon", " rx "))


def _matches_capacity_preference(
    product: ComponentLike,
    *,
    ram_gb: int | None,
    storage_gb: int | None,
) -> bool:
    if product.category == ProductCategory.RAM and ram_gb is not None:
        capacity = _product_capacity(
            product,
            "capacity_gb",
            "ram_gb",
            "memory_gb",
            "capacity",
        )
        return capacity is not None and capacity == ram_gb
    if product.category == ProductCategory.STORAGE and storage_gb is not None:
        capacity = _product_capacity(
            product,
            "capacity_gb",
            "storage_gb",
            "ssd_gb",
            "capacity",
        )
        return capacity is not None and capacity == storage_gb
    return True


def _upgradeability(product: ComponentLike) -> float | None:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    signals: list[float] = []
    for keys, maximum in (
        (("m2_slots", "m.2_slots"), 4.0),
        (("memory_slots", "dimm_slots", "ram_slots"), 4.0),
        (("max_memory_gb", "max_ram_gb", "memory_max_gb"), 256.0),
        (("pcie_x16_slots", "pcie_slots"), 4.0),
    ):
        value = next((specs[key] for key in keys if specs.get(key) not in (None, "")), None)
        amount = _num(value)
        if amount is not None and amount >= 0:
            signals.append(min(amount / maximum, 1.0))
    return sum(signals) / len(signals) if signals else None


def _performance(product: ComponentLike) -> float:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    category = product.category
    if category == ProductCategory.CPU:
        return (_num(specs.get("cores")) or 0.0) + (_num(specs.get("tdp")) or 0.0) / 1000
    if category == ProductCategory.GPU:
        gpu_power = _num(specs.get("tdp")) or _num(specs.get("tdp_reference_w")) or 0.0
        return _capacity(specs.get("vram")) * 10 + gpu_power / 50
    if category == ProductCategory.RAM:
        return _capacity(specs.get("capacity_gb"))
    if category == ProductCategory.STORAGE:
        return _capacity(specs.get("capacity_gb"))
    if category == ProductCategory.PSU:
        return (_num(specs.get("wattage")) or 0.0) / 100
    if category == ProductCategory.COOLER:
        return (_num(specs.get("tdp_rating")) or 0.0) / 100
    return 1.0


def _score(
    components: Sequence[PricedComponent],
    use_case: BuildUseCase,
    priority: BuildPriority = BuildPriority.BALANCED,
) -> float:
    weights = USE_CASE_WEIGHTS[use_case]
    if priority == BuildPriority.UPGRADEABILITY:
        weights = dict(weights)
        weights[ProductCategory.MOTHERBOARD] *= 3
    if priority == BuildPriority.MAXIMUM_PERFORMANCE:
        weights = dict(weights)
        weights[ProductCategory.CPU] *= 1.5
        weights[ProductCategory.GPU] *= 1.5
    if priority == BuildPriority.QUIET_OPERATION:
        power_penalty = 0.0
        for item in components:
            if item.product.category in (ProductCategory.CPU, ProductCategory.GPU):
                specs = {
                    str(key).casefold(): value
                    for key, value in (item.product.specs or {}).items()
                }
                power = _num(
                    specs.get("tdp")
                    or specs.get("tdp_reference_w")
                    or specs.get("power_draw_w")
                )
                if power is not None:
                    power_penalty += power / 100
        return sum(
            weights.get(item.product.category, 0.0) * _performance(item.product)
            for item in components
        ) - power_penalty
    if priority == BuildPriority.BEST_VALUE:
        return sum(
            weights.get(item.product.category, 0.0)
            * _performance(item.product)
            / max(float(item.price_egp or 1), 1)
            * 10_000
            for item in components
        )
    score = sum(
        weights.get(item.product.category, 0.0) * _performance(item.product) for item in components
    )
    if priority == BuildPriority.UPGRADEABILITY:
        score += sum(
            _upgradeability(item.product) or 0.0
            for item in components
            if item.product.category == ProductCategory.MOTHERBOARD
        ) * 10
    return score


def _optimizer_ready(product: ComponentLike) -> bool:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    if product.category == ProductCategory.CASE and not specs.get("form_factor"):
        return bool(specs.get("supported_form_factors"))
    if product.category == ProductCategory.GPU:
        return any(specs.get(key) not in (None, "", [], {}) for key in ("tdp", "tdp_reference_w"))
    required = {
        ProductCategory.CPU: ("socket", "tdp"),
        ProductCategory.MOTHERBOARD: ("socket", "memory", "form_factor"),
        ProductCategory.RAM: ("type",),
        ProductCategory.PSU: ("wattage",),
        ProductCategory.CASE: ("form_factor",),
        ProductCategory.STORAGE: ("interface",),
        ProductCategory.COOLER: ("sockets",),
    }.get(product.category, ())
    return all(specs.get(key) not in (None, "", [], {}) for key in required)


def _select_candidates(candidates: Sequence[PricedComponent]) -> list[PricedComponent]:
    priced = [item for item in candidates if item.price_egp is not None]
    by_price = sorted(
        priced,
        key=lambda item: (
            item.price_egp,
            -_performance(item.product),
            item.product.id,
        ),
    )
    by_value = sorted(
        priced,
        key=lambda item: (
            -_performance(item.product) / float(item.price_egp or 1),
            item.price_egp,
            item.product.id,
        ),
    )
    by_performance = sorted(
        priced,
        key=lambda item: (
            -_performance(item.product),
            item.price_egp,
            item.product.id,
        ),
    )
    selected: dict[int, PricedComponent] = {}
    for item in (
        by_price[:_CANDIDATE_LIMIT]
        + by_value[:_CANDIDATE_LIMIT]
        + by_performance[:_CANDIDATE_LIMIT]
    ):
        selected[item.product.id] = item
    return list(selected.values())


def _prune(
    partials: Sequence[tuple[tuple[PricedComponent, ...], Decimal]],
    use_case: BuildUseCase,
    limit: int,
    priority: BuildPriority = BuildPriority.BALANCED,
) -> list[tuple[tuple[PricedComponent, ...], Decimal]]:
    by_score = sorted(
        partials,
        key=lambda item: (
            -_score(item[0], use_case, priority),
            item[1],
            tuple(component.product.id for component in item[0]),
        ),
    )
    by_price = sorted(
        partials,
        key=lambda item: (
            item[1],
            -_score(item[0], use_case, priority),
            tuple(component.product.id for component in item[0]),
        ),
    )
    chosen: dict[tuple[int, ...], tuple[tuple[PricedComponent, ...], Decimal]] = {}
    for item in by_score[: limit // 2] + by_price[: limit // 2]:
        key = tuple(sorted(component.product.id for component in item[0]))
        chosen[key] = item
    return list(chosen.values())


def _optimize_at_budget(
    components: Sequence[PricedComponent],
    *,
    budget_egp: Decimal,
    use_case: BuildUseCase,
    max_results: int,
    priority: BuildPriority = BuildPriority.BALANCED,
    ram_gb: int | None = None,
    storage_gb: int | None = None,
    gpu_preference: BuildGpuPreference | None = None,
    local_warranty: bool = False,
    pickup_or_shipping: bool = False,
) -> list[BuildResult]:
    """Search one hard price ceiling for complete, compatible builds."""
    if budget_egp <= 0:
        return []

    pools: dict[ProductCategory, list[PricedComponent]] = defaultdict(list)
    for item in components:
        if item.price_egp is None or item.price_egp > budget_egp:
            continue
        if item.product.category not in BUILDER_CATEGORIES:
            continue
        if not _optimizer_ready(item.product):
            continue
        if (
            priority == BuildPriority.UPGRADEABILITY
            and item.product.category == ProductCategory.MOTHERBOARD
            and _upgradeability(item.product) is None
        ):
            continue
        if item.product.category == ProductCategory.GPU:
            if gpu_preference == BuildGpuPreference.INTEGRATED:
                continue
            if not _matches_gpu_preference(item.product, gpu_preference):
                continue
        if (
            gpu_preference == BuildGpuPreference.INTEGRATED
            and item.product.category == ProductCategory.CPU
            and not has_integrated_graphics(item.product)
        ):
            continue
        if not _matches_capacity_preference(
            item.product,
            ram_gb=ram_gb,
            storage_gb=storage_gb,
        ):
            continue
        if local_warranty and not _has_local_warranty(item.product):
            continue
        if pickup_or_shipping and not _has_pickup_or_shipping(item.product):
            continue
        pools[item.product.category].append(item)

    required_categories = (
        tuple(category for category in REQUIRED_CATEGORIES if category != ProductCategory.GPU)
        if gpu_preference == BuildGpuPreference.INTEGRATED
        else REQUIRED_CATEGORIES
    )
    for category in required_categories:
        if not pools.get(category):
            return []

    selected_pools = {
        category: _select_candidates(candidates) for category, candidates in pools.items()
    }
    partials: list[tuple[tuple[PricedComponent, ...], Decimal]] = [((), Decimal("0"))]
    for category in BUILDER_CATEGORIES:
        candidates = selected_pools.get(category)
        if not candidates:
            continue
        next_partials: list[tuple[tuple[PricedComponent, ...], Decimal]] = []
        for partial, total in partials:
            for candidate in candidates:
                new_total = total + (candidate.price_egp or Decimal("0"))
                if new_total > budget_egp:
                    continue
                trial = (*partial, candidate)
                if has_partial_conflict([item.product for item in trial]):
                    continue
                next_partials.append((trial, new_total))
        partials = _prune(next_partials, use_case, _BEAM_WIDTH, priority)
        if not partials:
            return []

    results: dict[tuple[int, ...], BuildResult] = {}
    for partial, _ in partials:
        result = build_result(partial)
        if not result.compatible:
            continue
        key = tuple(sorted(item.product.id for item in result.components))
        results[key] = replace(
            result,
            score=_score(result.components, use_case, priority),
        )

    ordered = sorted(
        results.values(),
        key=lambda result: (
            -result.score,
            result.total_egp if result.total_egp is not None else Decimal("Infinity"),
            tuple(item.product.id for item in result.components),
        ),
    )
    return ordered[:max_results]


def optimize_from_components(
    components: Sequence[PricedComponent],
    *,
    budget_egp: Decimal,
    use_case: BuildUseCase,
    max_results: int = 3,
    max_over_budget_ratio: Decimal = Decimal("0.20"),
    priority: BuildPriority = BuildPriority.BALANCED,
    ram_gb: int | None = None,
    storage_gb: int | None = None,
    gpu_preference: BuildGpuPreference | None = None,
    local_warranty: bool = False,
    pickup_or_shipping: bool = False,
) -> list[BuildResult]:
    """Return in-budget builds first; otherwise bounded near-budget builds.

    The fallback never relaxes compatibility or offer eligibility. It only raises
    the price ceiling, and only when no complete compatible in-budget result exists.
    """
    in_budget = _optimize_at_budget(
        components,
        budget_egp=budget_egp,
        use_case=use_case,
        max_results=max_results,
        priority=priority,
        ram_gb=ram_gb,
        storage_gb=storage_gb,
        gpu_preference=gpu_preference,
        local_warranty=local_warranty,
        pickup_or_shipping=pickup_or_shipping,
    )
    if in_budget or max_over_budget_ratio <= 0:
        return in_budget

    ceiling = budget_egp * (Decimal("1") + max_over_budget_ratio)
    near_budget = _optimize_at_budget(
        components,
        budget_egp=ceiling,
        use_case=use_case,
        max_results=max_results,
        priority=priority,
        ram_gb=ram_gb,
        storage_gb=storage_gb,
        gpu_preference=gpu_preference,
        local_warranty=local_warranty,
        pickup_or_shipping=pickup_or_shipping,
    )
    return [
        result
        for result in near_budget
        if result.total_egp is not None and result.total_egp > budget_egp
    ][:max_results]


async def optimize_builds(
    db: AsyncSession,
    *,
    budget_egp: Decimal,
    use_case: BuildUseCase,
    max_results: int = 3,
    priority: BuildPriority = BuildPriority.BALANCED,
    ram_gb: int | None = None,
    storage_gb: int | None = None,
    gpu_preference: BuildGpuPreference | None = None,
    local_warranty: bool = False,
    pickup_or_shipping: bool = False,
) -> list[BuildResult]:
    stmt = (
        select(Product)
        .where(Product.is_active.is_(True), Product.category.in_(BUILDER_CATEGORIES))
        .options(selectinload(Product.offers).selectinload(Offer.merchant))
    )
    products = list((await db.scalars(stmt)).all())
    components = [_best_priced_component(product) for product in products]
    return optimize_from_components(
        components,
        budget_egp=budget_egp,
        use_case=use_case,
        max_results=max_results,
        priority=priority,
        ram_gb=ram_gb,
        storage_gb=storage_gb,
        gpu_preference=gpu_preference,
        local_warranty=local_warranty,
        pickup_or_shipping=pickup_or_shipping,
    )


async def compatible_build_budget_guidance(
    db: AsyncSession,
    *,
    use_case: BuildUseCase,
    budget_egp: Decimal,
    priority: BuildPriority = BuildPriority.BALANCED,
    ram_gb: int | None = None,
    storage_gb: int | None = None,
    gpu_preference: BuildGpuPreference | None = None,
    local_warranty: bool = False,
    pickup_or_shipping: bool = False,
) -> tuple[Decimal | None, Decimal | None, Decimal | None]:
    """Find nearby budget options from the full set of priced compatible builds."""
    stmt = (
        select(Product)
        .where(Product.is_active.is_(True), Product.category.in_(BUILDER_CATEGORIES))
        .options(selectinload(Product.offers).selectinload(Offer.merchant))
    )
    products = list((await db.scalars(stmt)).all())
    components = [_best_priced_component(product) for product in products]
    prices_by_category: dict[ProductCategory, list[Decimal]] = defaultdict(list)
    for item in components:
        if item.price_egp is not None and _optimizer_ready(item.product):
            prices_by_category[item.product.category].append(item.price_egp)
    required_categories = (
        tuple(category for category in REQUIRED_CATEGORIES if category != ProductCategory.GPU)
        if gpu_preference == BuildGpuPreference.INTEGRATED
        else REQUIRED_CATEGORIES
    )
    if any(not prices_by_category.get(category) for category in required_categories):
        return None, None, None

    ceiling = sum(
        (max(prices) for prices in prices_by_category.values()), Decimal("0")
    )
    results = _optimize_at_budget(
        components,
        budget_egp=ceiling,
        use_case=use_case,
        max_results=1000,
        priority=priority,
        ram_gb=ram_gb,
        storage_gb=storage_gb,
        gpu_preference=gpu_preference,
        local_warranty=local_warranty,
        pickup_or_shipping=pickup_or_shipping,
    )
    totals = [
        result.total_egp for result in results if result.total_egp is not None
    ]
    return (
        max((total for total in totals if total < budget_egp), default=None),
        min((total for total in totals if total > budget_egp), default=None),
        min(totals, default=None),
    )
