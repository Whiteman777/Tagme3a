"""PC builder request/response schemas."""

import json
from datetime import datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.models.catalog import ProductCategory


class BuildUseCase(StrEnum):
    GAMING = "gaming"
    ENGINEERING = "engineering"
    EDITING = "editing"
    THREE_D = "3d"
    STUDENT = "student"


class BuildGpuPreference(StrEnum):
    INTEGRATED = "integrated"
    NVIDIA = "nvidia"
    AMD = "amd"


class BuildPriority(StrEnum):
    MAXIMUM_PERFORMANCE = "maximum_performance"
    BEST_VALUE = "best_value"
    UPGRADEABILITY = "upgradeability"
    QUIET_OPERATION = "quiet_operation"
    BALANCED = "balanced"


class BuildIssueRead(BaseModel):
    severity: str
    code: str
    message: str
    components: list[str] = Field(default_factory=list)


class BuildComponentRead(BaseModel):
    product_id: int
    category: ProductCategory
    brand: str
    model: str
    name: str
    price_egp: Decimal | None = None
    merchant_key: str | None = None
    offer_url: str | None = None


class RecommendationSource(BaseModel):
    id: str
    label: str
    url: str


class BuildReport(BaseModel):
    compatible: bool
    complete: bool
    total_egp: Decimal | None = None
    estimated_load_w: int | None = None
    recommended_psu_w: int | None = None
    score: float | None = None
    components: list[BuildComponentRead] = Field(default_factory=list)
    issues: list[BuildIssueRead] = Field(default_factory=list)
    explanation: str = ""
    explanation_source: Literal["ai", "deterministic"] = "deterministic"
    sources: list[RecommendationSource] = Field(default_factory=list)


class BuildValidateRequest(BaseModel):
    product_ids: list[int] = Field(min_length=1, max_length=16)


class BuildOptimizeRequest(BaseModel):
    budget_egp: Decimal = Field(gt=0)
    use_case: BuildUseCase = BuildUseCase.GAMING
    priority: BuildPriority = BuildPriority.BALANCED
    ram_gb: int | None = Field(default=None, gt=0, le=256)
    storage_gb: int | None = Field(default=None, gt=0, le=16384)
    gpu_preference: BuildGpuPreference | None = None
    local_warranty: bool = False
    pickup_or_shipping: bool = False
    max_results: int = Field(default=3, ge=1, le=5)


class BuildOptimizeResponse(BaseModel):
    budget_egp: Decimal
    use_case: BuildUseCase
    lower_budget_egp: Decimal | None = None
    upper_budget_egp: Decimal | None = None
    minimum_budget_egp: Decimal | None = None
    builds: list[BuildReport] = Field(default_factory=list)


class SavedBuildCreate(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    product_ids: list[int] = Field(min_length=1, max_length=16)

    @field_validator("name")
    @classmethod
    def _name_is_not_blank(cls, value: str) -> str:
        stripped = value.strip()
        if not stripped:
            raise ValueError("name cannot be blank")
        return stripped


class SavedBuildRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    product_ids: list[int]
    created_at: datetime
    updated_at: datetime
    report: BuildReport


class SavedBuildUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    product_ids: list[int] | None = Field(default=None, min_length=1, max_length=16)

    @field_validator("name")
    @classmethod
    def _name_is_not_blank(cls, value: str | None) -> str | None:
        if value is None:
            return None
        stripped = value.strip()
        if not stripped:
            raise ValueError("name cannot be blank")
        return stripped


class SavedRecommendationCreate(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    kind: Literal["desktop", "laptop"]
    payload: dict[str, Any]

    @field_validator("name")
    @classmethod
    def _name_is_not_blank(cls, value: str) -> str:
        stripped = value.strip()
        if not stripped:
            raise ValueError("name cannot be blank")
        return stripped

    @model_validator(mode="after")
    def _payload_stays_small(self) -> "SavedRecommendationCreate":
        payload_size = len(json.dumps(self.payload, ensure_ascii=False).encode("utf-8"))
        if payload_size > 32_768:
            raise ValueError("payload cannot exceed 32 KiB")
        if self.kind == "desktop":
            product_ids = self.payload.get("product_ids")
            if (
                not isinstance(product_ids, list)
                or not product_ids
                or len(product_ids) > 16
                or any(type(product_id) is not int for product_id in product_ids)
            ):
                raise ValueError(
                    "desktop recommendations require 1 to 16 product IDs"
                )
        return self


class SavedRecommendationUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    payload: dict[str, Any] | None = None

    @field_validator("name")
    @classmethod
    def _name_is_not_blank(cls, value: str | None) -> str | None:
        if value is None:
            return None
        stripped = value.strip()
        if not stripped:
            raise ValueError("name cannot be blank")
        return stripped

    @model_validator(mode="after")
    def _update_has_changes(self) -> "SavedRecommendationUpdate":
        if self.name is None and self.payload is None:
            raise ValueError("at least one field must be updated")
        if self.payload is not None:
            payload_size = len(
                json.dumps(self.payload, ensure_ascii=False).encode("utf-8")
            )
            if payload_size > 32_768:
                raise ValueError("payload cannot exceed 32 KiB")
        return self


class SavedRecommendationRead(BaseModel):
    id: str
    name: str
    kind: Literal["desktop", "laptop"]
    payload: dict[str, Any]
    created_at: datetime
    updated_at: datetime
