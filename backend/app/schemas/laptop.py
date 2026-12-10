"""Laptop recommender request/response schemas."""

from decimal import Decimal
from enum import StrEnum
from typing import Literal

from pydantic import BaseModel, Field

from app.schemas.builder import RecommendationSource


class LaptopUseCase(StrEnum):
    GAMING = "gaming"
    ENGINEERING = "engineering"
    EDITING = "editing"
    THREE_D = "3d"
    STUDENT = "student"


class LaptopPriority(StrEnum):
    MAXIMUM_PERFORMANCE = "maximum_performance"
    BEST_VALUE = "best_value"
    PORTABILITY = "portability"
    BATTERY_LIFE = "battery_life"
    BALANCED = "balanced"


class LaptopScreenSize(StrEnum):
    THIRTEEN_TO_FOURTEEN = "13-14"
    FIFTEEN_TO_SIXTEEN = "15-16"
    SEVENTEEN_PLUS = "17+"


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
    explanation: str = ""
    explanation_source: Literal["ai", "deterministic"] = "deterministic"
    sources: list[RecommendationSource] = Field(default_factory=list)


class LaptopRecommendResponse(BaseModel):
    use_case: LaptopUseCase
    priority: LaptopPriority = LaptopPriority.BALANCED
    budget_egp: Decimal
    budget_tier: BudgetTier
    scoring_version: str
    total_candidates: int
    insufficient_data: int = 0
    unpriced_candidates: int = 0
    lower_budget_egp: Decimal | None = None
    upper_budget_egp: Decimal | None = None
    minimum_budget_egp: Decimal | None = None
    recommendations: list[LaptopRecommendation] = Field(default_factory=list)
