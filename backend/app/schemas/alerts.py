"""Price alert, device token, analytics and stale-price schemas."""

from datetime import datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.models.alerts import AlertMode, DevicePlatform


class AlertCreate(BaseModel):
    product_id: int = Field(gt=0)
    mode: AlertMode = AlertMode.ANY_DROP
    target_price_egp: Decimal | None = Field(default=None, gt=0)

    @model_validator(mode="after")
    def _mode_matches_threshold(self) -> "AlertCreate":
        if self.mode == AlertMode.TARGET_PRICE and self.target_price_egp is None:
            raise ValueError("target_price_egp is required when mode is target_price")
        if self.mode == AlertMode.ANY_DROP and self.target_price_egp is not None:
            raise ValueError("target_price_egp is only valid when mode is target_price")
        return self


class AlertUpdate(BaseModel):
    mode: AlertMode | None = None
    target_price_egp: Decimal | None = Field(default=None, gt=0)
    is_active: bool | None = None


class AlertRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    product_id: int
    product_slug: str
    product_name: str
    product_name_ar: str | None
    image_url: str | None
    mode: AlertMode
    target_price_egp: Decimal | None
    current_price_egp: Decimal | None
    merchant_key: str | None
    offer_url: str | None
    drop_percent: float
    last_checked_at: datetime | None
    is_stale: bool
    is_active: bool
    last_notified_at: datetime | None
    last_notified_price_egp: Decimal | None
    created_at: datetime
    updated_at: datetime


class DeviceTokenRegister(BaseModel):
    token: str = Field(min_length=1, max_length=512)
    platform: DevicePlatform = DevicePlatform.UNKNOWN

    @field_validator("token")
    @classmethod
    def _token_is_not_blank(cls, value: str) -> str:
        stripped = value.strip()
        if not stripped:
            raise ValueError("token cannot be blank")
        return stripped


class DeviceTokenRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    token: str
    platform: DevicePlatform
    is_active: bool
    created_at: datetime
    updated_at: datetime


class AnalyticsEventName(StrEnum):
    APP_OPEN = "app_open"
    PRODUCT_VIEW = "product_view"
    SEARCH = "search"
    BUILD_VALIDATED = "build_validated"
    BUILD_SAVED = "build_saved"
    LAPTOP_RECOMMENDED = "laptop_recommended"
    ALERT_CREATED = "alert_created"
    ALERT_DELETED = "alert_deleted"
    ALERT_OPENED = "alert_opened"


class AnalyticsEventCreate(BaseModel):
    name: AnalyticsEventName
    platform: DevicePlatform = DevicePlatform.UNKNOWN
    app_version: str | None = Field(default=None, max_length=32)
    properties: dict[str, Any] = Field(default_factory=dict)

    @field_validator("properties")
    @classmethod
    def _properties_stay_small(cls, value: dict[str, Any]) -> dict[str, Any]:
        if len(value) > 24:
            raise ValueError("properties cannot contain more than 24 keys")
        for key, item in value.items():
            if len(str(key)) > 48:
                raise ValueError("property keys cannot be longer than 48 characters")
            if isinstance(item, (dict, list)):
                raise ValueError("property values must be scalar")
            if isinstance(item, str) and len(item) > 256:
                raise ValueError("property string values cannot exceed 256 characters")
        return value


class AnalyticsEventRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    platform: DevicePlatform
    app_version: str | None
    properties: dict[str, Any]
    occurred_at: datetime
