"""Deterministic laptop recommendations by use case and budget."""

from decimal import Decimal

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.db import get_db
from app.schemas.laptop import (
    LaptopRecommendResponse,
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
    db: AsyncSession = Depends(get_db),
) -> LaptopRecommendResponse:
    result = await recommend_laptops(
        db,
        use_case=use_case,
        budget_egp=budget,
        limit=limit,
    )
    return LaptopRecommendResponse(
        use_case=use_case,
        budget_egp=budget,
        budget_tier=budget_tier(budget),
        scoring_version=SCORING_VERSION,
        total_candidates=result.total_candidates,
        insufficient_data=result.insufficient_data,
        unpriced_candidates=result.unpriced_candidates,
        recommendations=list(result.recommendations),
    )
