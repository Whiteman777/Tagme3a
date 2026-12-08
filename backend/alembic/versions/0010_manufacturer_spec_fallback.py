"""cache one-time official manufacturer specification lookup

Revision ID: 0010
Revises: 0009
Create Date: 2026-12-08
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0010"
down_revision: str | None = "0009"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "products",
        sa.Column(
            "manufacturer_specs_status",
            sa.String(length=16),
            server_default="pending",
            nullable=False,
        ),
    )
    op.add_column(
        "products",
        sa.Column("manufacturer_specs_attempted_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column(
        "products",
        sa.Column("manufacturer_specs_url", sa.String(length=2048), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("products", "manufacturer_specs_url")
    op.drop_column("products", "manufacturer_specs_attempted_at")
    op.drop_column("products", "manufacturer_specs_status")
