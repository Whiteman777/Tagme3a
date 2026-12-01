"""Owner-scoped price alerts, FCM device tokens and product analytics events."""

from datetime import datetime
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import (
    JSON,
    Boolean,
    DateTime,
    Enum,
    ForeignKey,
    Index,
    Numeric,
    String,
    UniqueConstraint,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base


class AlertMode(StrEnum):
    ANY_DROP = "any_drop"
    TARGET_PRICE = "target_price"


class DevicePlatform(StrEnum):
    ANDROID = "android"
    IOS = "ios"
    WEB = "web"
    UNKNOWN = "unknown"


def _alert_mode_column() -> Enum:
    return Enum(
        AlertMode,
        native_enum=False,
        values_callable=lambda enum: [member.value for member in enum],
    )


def _platform_column() -> Enum:
    return Enum(
        DevicePlatform,
        native_enum=False,
        values_callable=lambda enum: [member.value for member in enum],
    )


class PriceAlert(Base):
    """One user's price watch on one canonical product."""

    __tablename__ = "alerts"
    __table_args__ = (
        UniqueConstraint("user_id", "product_id", name="uq_alerts_user_product"),
        Index("ix_alerts_user_created", "user_id", "created_at"),
        Index("ix_alerts_active_product", "is_active", "product_id"),
    )

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    product_id: Mapped[int] = mapped_column(
        ForeignKey("products.id", ondelete="CASCADE"), index=True, nullable=False
    )
    mode: Mapped[AlertMode] = mapped_column(
        _alert_mode_column(),
        default=AlertMode.ANY_DROP,
        server_default=AlertMode.ANY_DROP.value,
        nullable=False,
    )
    target_price_egp: Mapped[Decimal | None] = mapped_column(Numeric(12, 2), nullable=True)
    is_active: Mapped[bool] = mapped_column(
        Boolean, default=True, server_default="true", nullable=False
    )
    last_notified_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    last_notified_price_egp: Mapped[Decimal | None] = mapped_column(Numeric(12, 2), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False
    )


class DeviceToken(Base):
    """An FCM registration token. One row per live installation."""

    __tablename__ = "device_tokens"
    __table_args__ = (Index("ix_device_tokens_user_active", "user_id", "is_active"),)

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    token: Mapped[str] = mapped_column(String(512), unique=True, index=True, nullable=False)
    platform: Mapped[DevicePlatform] = mapped_column(
        _platform_column(),
        default=DevicePlatform.UNKNOWN,
        server_default=DevicePlatform.UNKNOWN.value,
        nullable=False,
    )
    is_active: Mapped[bool] = mapped_column(
        Boolean, default=True, server_default="true", nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False
    )


class AnalyticsEvent(Base):
    """Minimal first-party product event. Never stores free-form personal data."""

    __tablename__ = "analytics_events"
    __table_args__ = (
        Index("ix_analytics_events_name_time", "name", "occurred_at"),
        Index("ix_analytics_events_occurred", "occurred_at"),
    )

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), index=True, nullable=True
    )
    name: Mapped[str] = mapped_column(String(64), nullable=False)
    platform: Mapped[DevicePlatform] = mapped_column(
        _platform_column(),
        default=DevicePlatform.UNKNOWN,
        server_default=DevicePlatform.UNKNOWN.value,
        nullable=False,
    )
    app_version: Mapped[str | None] = mapped_column(String(32), nullable=True)
    properties: Mapped[dict] = mapped_column(
        JSON, default=dict, server_default="{}", nullable=False
    )
    occurred_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
