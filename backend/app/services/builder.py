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
from app.schemas.builder import BuildUseCase
from app.services.compatibility import (
    BUILDER_CATEGORIES,
    CATEGORY_ORDER,
    REQUIRED_CATEGORIES,
    BuildIssue,
    CompatibilityReport,
    ComponentLike,
    evaluate_build,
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
    best, _ = rank_offers(offers)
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


def _performance(product: ComponentLike) -> float:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    category = product.category
    if category == ProductCategory.CPU:
        return (_num(specs.get("cores")) or 0.0) + (_num(specs.get("tdp")) or 0.0) / 1000
    if category == ProductCategory.GPU:
        return _capacity(specs.get("vram")) * 10 + (_num(specs.get("tdp")) or 0.0) / 50
    if category == ProductCategory.RAM:
        return _capacity(specs.get("capacity_gb"))
    if category == ProductCategory.STORAGE:
        return _capacity(specs.get("capacity_gb"))
    if category == ProductCategory.PSU:
        return (_num(specs.get("wattage")) or 0.0) / 100
    if category == ProductCategory.COOLER:
        return (_num(specs.get("tdp_rating")) or 0.0) / 100
    return 1.0


def _score(components: Sequence[PricedComponent], use_case: BuildUseCase) -> float:
    weights = USE_CASE_WEIGHTS[use_case]
    return sum(
        weights.get(item.product.category, 0.0) * _performance(item.product) for item in components
    )


def _optimizer_ready(product: ComponentLike) -> bool:
    specs = {str(key).casefold(): value for key, value in (product.specs or {}).items()}
    required = {
        ProductCategory.CPU: ("socket", "tdp"),
        ProductCategory.MOTHERBOARD: ("socket", "memory", "form_factor"),
        ProductCategory.RAM: ("type",),
        ProductCategory.GPU: ("tdp",),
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
    selected: dict[int, PricedComponent] = {}
    for item in by_price[:_CANDIDATE_LIMIT] + by_value[:_CANDIDATE_LIMIT]:
        selected[item.product.id] = item
    return list(selected.values())


def _prune(
    partials: Sequence[tuple[tuple[PricedComponent, ...], Decimal]],
    use_case: BuildUseCase,
    limit: int,
) -> list[tuple[tuple[PricedComponent, ...], Decimal]]:
    by_score = sorted(
        partials,
        key=lambda item: (
            -_score(item[0], use_case),
            item[1],
            tuple(component.product.id for component in item[0]),
        ),
    )
    by_price = sorted(
        partials,
        key=lambda item: (
            item[1],
            -_score(item[0], use_case),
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
        pools[item.product.category].append(item)

    for category in REQUIRED_CATEGORIES:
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
        partials = _prune(next_partials, use_case, _BEAM_WIDTH)
        if not partials:
            return []

    results: dict[tuple[int, ...], BuildResult] = {}
    for partial, _ in partials:
        result = build_result(partial)
        if not result.compatible:
            continue
        key = tuple(sorted(item.product.id for item in result.components))
        results[key] = replace(result, score=_score(result.components, use_case))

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
    )
    if in_budget or max_over_budget_ratio <= 0:
        return in_budget

    ceiling = budget_egp * (Decimal("1") + max_over_budget_ratio)
    near_budget = _optimize_at_budget(
        components,
        budget_egp=ceiling,
        use_case=use_case,
        max_results=max_results,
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
    )
