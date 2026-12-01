"""price alerts, FCM device tokens and analytics events

Revision ID: 0006
Revises: 0005
Create Date: 2026-11-30
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0006"
down_revision: str | None = "0005"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "alerts",
        sa.Column("id", sa.Integer(), autoincrement=True, nullable=False),
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("product_id", sa.Integer(), nullable=False),
        sa.Column(
            "mode",
            sa.Enum("any_drop", "target_price", name="alertmode", native_enum=False),
            server_default="any_drop",
            nullable=False,
        ),
        sa.Column(
            "target_price_egp", sa.Numeric(precision=12, scale=2), nullable=True
        ),
        sa.Column(
            "is_active", sa.Boolean(), server_default=sa.text("true"), nullable=False
        ),
        sa.Column(
            "last_notified_at", sa.DateTime(timezone=True), nullable=True
        ),
        sa.Column(
            "last_notified_price_egp",
            sa.Numeric(precision=12, scale=2),
            nullable=True,
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["product_id"], ["products.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "product_id", name="uq_alerts_user_product"),
    )
    op.create_index("ix_alerts_user_id", "alerts", ["user_id"], unique=False)
    op.create_index("ix_alerts_product_id", "alerts", ["product_id"], unique=False)
    op.create_index(
        "ix_alerts_user_created", "alerts", ["user_id", "created_at"], unique=False
    )
    op.create_index(
        "ix_alerts_active_product", "alerts", ["is_active", "product_id"], unique=False
    )

    op.create_table(
        "device_tokens",
        sa.Column("id", sa.Integer(), autoincrement=True, nullable=False),
        sa.Column("user_id", sa.Integer(), nullable=False),
        sa.Column("token", sa.String(length=512), nullable=False),
        sa.Column(
            "platform",
            sa.Enum(
                "android",
                "ios",
                "web",
                "unknown",
                name="deviceplatform",
                native_enum=False,
            ),
            server_default="unknown",
            nullable=False,
        ),
        sa.Column(
            "is_active", sa.Boolean(), server_default=sa.text("true"), nullable=False
        ),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_device_tokens_user_id", "device_tokens", ["user_id"], unique=False)
    op.create_index("ix_device_tokens_token", "device_tokens", ["token"], unique=True)
    op.create_index(
        "ix_device_tokens_user_active",
        "device_tokens",
        ["user_id", "is_active"],
        unique=False,
    )

    op.create_table(
        "analytics_events",
        sa.Column("id", sa.Integer(), autoincrement=True, nullable=False),
        sa.Column("user_id", sa.Integer(), nullable=True),
        sa.Column("name", sa.String(length=64), nullable=False),
        sa.Column(
            "platform",
            sa.Enum(
                "android",
                "ios",
                "web",
                "unknown",
                name="deviceplatform",
                native_enum=False,
            ),
            server_default="unknown",
            nullable=False,
        ),
        sa.Column("app_version", sa.String(length=32), nullable=True),
        sa.Column(
            "properties", sa.JSON(), server_default=sa.text("'{}'"), nullable=False
        ),
        sa.Column(
            "occurred_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        "ix_analytics_events_user_id", "analytics_events", ["user_id"], unique=False
    )
    op.create_index(
        "ix_analytics_events_name_time",
        "analytics_events",
        ["name", "occurred_at"],
        unique=False,
    )
    op.create_index(
        "ix_analytics_events_occurred",
        "analytics_events",
        ["occurred_at"],
        unique=False,
    )


def downgrade() -> None:
    op.drop_table("analytics_events")
    op.drop_table("device_tokens")
    op.drop_table("alerts")
