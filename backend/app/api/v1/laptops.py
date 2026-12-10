"""Deterministic laptop recommendations by use case and budget."""

from decimal import Decimal

from fastapi import APIRouter, Depends, Query, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import get_db
from app.schemas.builder import BuildGpuPreference
from app.schemas.laptop import (
    LaptopPriority,
    LaptopRecommendation,
    LaptopRecommendResponse,
    LaptopScreenSize,
    LaptopUseCase,
)
from app.services.recommendation_explanations import explain_recommendations
from app.services.recommender import (
    SCORING_VERSION,
    budget_tier,
    recommend_laptops,
)

router = APIRouter(prefix="/laptops", tags=["laptops"])

_MAX_BUDGET = Decimal("10000000")


@router.get(
    "/recommend",
    response_model=LaptopRecommendResponse,
    summary="Rank laptops for a use case inside a budget",
)
async def recommend(
    request: Request,
    use_case: LaptopUseCase = Query(description="Target workload"),
    budget: Decimal = Query(gt=0, le=float(_MAX_BUDGET), description="Maximum price in EGP"),
    limit: int = Query(default=3, ge=1, le=10),
    priority: LaptopPriority = Query(default=LaptopPriority.BALANCED),
    ram_gb: int | None = Query(default=None, gt=0, le=256),
    storage_gb: int | None = Query(default=None, gt=0, le=16384),
    gpu_preference: BuildGpuPreference | None = Query(default=None),
    screen_size: LaptopScreenSize | None = Query(default=None),
    brand: str | None = Query(default=None, min_length=1, max_length=80),
    local_warranty: bool = Query(default=False),
    pickup_or_shipping: bool = Query(default=False),
    db: AsyncSession = Depends(get_db),
) -> LaptopRecommendResponse:
    result = await recommend_laptops(
        db,
        use_case=use_case,
        budget_egp=budget,
        limit=limit,
        priority=priority,
        ram_gb=ram_gb,
        storage_gb=storage_gb,
        gpu_preference=gpu_preference,
        screen_size=screen_size,
        brand=brand,
        local_warranty=local_warranty,
        pickup_or_shipping=pickup_or_shipping,
    )
    explanation_entries = []
    for index, recommendation in enumerate(result.recommendations):
        score_factors = sorted(
            (
                dimension
                for dimension in recommendation.breakdown
                if dimension.raw is not None and dimension.contribution is not None
            ),
            key=lambda dimension: dimension.contribution or 0,
            reverse=True,
        )[:3]
        preferences: dict[str, object] = {}
        if ram_gb is not None:
            preferences["ram_gb"] = ram_gb
        if storage_gb is not None:
            preferences["storage_gb"] = storage_gb
        if gpu_preference is not None:
            preferences["gpu_preference"] = gpu_preference.value
        if screen_size is not None:
            preferences["screen_size"] = screen_size.value
        if brand is not None:
            preferences["brand"] = brand
        if local_warranty:
            preferences["local_warranty"] = True
        if pickup_or_shipping:
            preferences["pickup_or_shipping"] = True
        claims: dict[str, object] = {
            "score_reason": {
                "is_top_choice": index == 0,
                "use_case": use_case.value,
                "priority": priority.value,
                "score": recommendation.score,
                "coverage": recommendation.spec_coverage,
                "factors": [
                    {
                        "key": dimension.key,
                        "raw": dimension.raw,
                        "points": dimension.contribution,
                    }
                    for dimension in score_factors
                ],
                "preferences": preferences,
            },
            "fit": use_case.value,
        }
        claims["budget_fit" if recommendation.price_egp <= budget else "over_budget"] = (
            recommendation.price_egp,
            budget,
        )
        for dimension in recommendation.breakdown:
            if dimension.raw and (dimension.contribution or 0) > 0:
                claims[f"spec:{dimension.key}"] = (
                    dimension.key,
                    dimension.raw,
                )
        explanation_entries.append(
            {
                "id": str(recommendation.product_id),
                "claims": claims,
                "sources": (
                    {f"product:{recommendation.product_id}": recommendation.offer_url}
                    if recommendation.offer_url
                    else {}
                ),
            }
        )
    explanations = await explain_recommendations(
        explanation_entries,
        language=request.headers.get("accept-language", "en"),
    )
    recommendations = [
        LaptopRecommendation.model_validate(
            {
                **recommendation.model_dump(),
                **explanations.get(str(recommendation.product_id), {}),
            }
        )
        for recommendation in result.recommendations
    ]

    return LaptopRecommendResponse(
        use_case=use_case,
        priority=priority,
        budget_egp=budget,
        budget_tier=budget_tier(budget),
        scoring_version=SCORING_VERSION,
        total_candidates=result.total_candidates,
        insufficient_data=result.insufficient_data,
        unpriced_candidates=result.unpriced_candidates,
        lower_budget_egp=result.lower_budget_egp,
        upper_budget_egp=result.upper_budget_egp,
        minimum_budget_egp=result.minimum_budget_egp,
        recommendations=recommendations,
    )
