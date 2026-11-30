"""PC builder request/response schemas."""

from datetime import datetime
from decimal import Decimal
from enum import StrEnum

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.models.catalog import ProductCategory


class BuildUseCase(StrEnum):
    GAMING = "gaming"
    ENGINEERING = "engineering"
    EDITING = "editing"
    THREE_D = "3d"
    STUDENT = "student"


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


class BuildReport(BaseModel):
    compatible: bool
    complete: bool
    total_egp: Decimal | None = None
    estimated_load_w: int | None = None
    recommended_psu_w: int | None = None
    score: float | None = None
    components: list[BuildComponentRead] = Field(default_factory=list)
    issues: list[BuildIssueRead] = Field(default_factory=list)


class BuildValidateRequest(BaseModel):
    product_ids: list[int] = Field(min_length=1, max_length=16)


class BuildOptimizeRequest(BaseModel):
    budget_egp: Decimal = Field(gt=0)
    use_case: BuildUseCase = BuildUseCase.GAMING
    max_results: int = Field(default=3, ge=1, le=5)


class BuildOptimizeResponse(BaseModel):
    budget_egp: Decimal
    use_case: BuildUseCase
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
