"""track one-time product specification enrichment

Revision ID: 0009
Revises: 0008
Create Date: 2026-12-08
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0009"
down_revision: str | None = "0008"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "products",
        sa.Column(
            "specs_enrichment_status",
            sa.String(length=16),
            server_default="pending",
            nullable=False,
        ),
    )
    op.add_column(
        "products",
        sa.Column("specs_enrichment_attempted_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column("products", sa.Column("specs_source_url", sa.String(length=2048), nullable=True))


def downgrade() -> None:
    op.drop_column("products", "specs_source_url")
    op.drop_column("products", "specs_enrichment_attempted_at")
    op.drop_column("products", "specs_enrichment_status")
