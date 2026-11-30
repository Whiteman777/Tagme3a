"""Laptop recommender request/response schemas."""

from decimal import Decimal
from enum import StrEnum

from pydantic import BaseModel, Field


class LaptopUseCase(StrEnum):
    GAMING = "gaming"
    ENGINEERING = "engineering"
    EDITING = "editing"
    THREE_D = "3d"
    STUDENT = "student"


class BudgetTier(StrEnum):
    ENTRY = "entry"
    MID = "mid"
    PREMIUM = "premium"
    ENTHUSIAST = "enthusiast"


class ScoreDimension(BaseModel):
    """One deterministic scoring signal, including its source and contribution."""

    key: str
    label: str
    raw: str | None = None
    source: str = "missing"
    normalized: float | None = None
    weight: float
    effective_weight: float = 0.0
    contribution: float | None = None


class LaptopRecommendation(BaseModel):
    product_id: int
    slug: str
    brand: str
    model: str
    name: str
    name_ar: str | None = None
    image_url: str | None = None
    price_egp: Decimal
    merchant_key: str | None = None
    offer_url: str | None = None
    score: float
    spec_coverage: float
    reasons: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)
    breakdown: list[ScoreDimension] = Field(default_factory=list)


class LaptopRecommendResponse(BaseModel):
    use_case: LaptopUseCase
    budget_egp: Decimal
    budget_tier: BudgetTier
    scoring_version: str
    total_candidates: int
    insufficient_data: int = 0
    unpriced_candidates: int = 0
    recommendations: list[LaptopRecommendation] = Field(default_factory=list)
