"""Deterministic laptop recommendations by use case and budget."""

from decimal import Decimal

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import get_db
from app.schemas.laptop import (
    BuildGpuPreference,
    LaptopRecommendResponse,
    LaptopPriority,
    LaptopScreenSize,
    LaptopUseCase,
)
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
    use_case: LaptopUseCase = Query(description="Target workload"),
    budget: Decimal = Query(
        gt=0, le=float(_MAX_BUDGET), description="Maximum price in EGP"
    ),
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
        recommendations=list(result.recommendations),
    )
