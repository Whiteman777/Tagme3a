"""track source-backed manual spec research per product

Revision ID: 0011
Revises: 0010
Create Date: 2026-12-08
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0011"
down_revision: str | None = "0010"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "products",
        sa.Column(
            "manual_spec_research_status",
            sa.String(length=16),
            server_default="pending",
            nullable=False,
        ),
    )
    op.add_column(
        "products",
        sa.Column("manual_spec_researched_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column(
        "products",
        sa.Column("manual_spec_source_url", sa.String(length=2048), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("products", "manual_spec_source_url")
    op.drop_column("products", "manual_spec_researched_at")
    op.drop_column("products", "manual_spec_research_status")
