"""add official DeepCool AK400 compatibility specifications

Revision ID: 0008
Revises: 0007
Create Date: 2026-12-05
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0008"
down_revision: str | None = "0007"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

AK400_SPECS = {
    "sockets": "AM5,AM4,LGA1700,LGA1200,LGA1151,LGA1150,LGA1155",
    "tdp_rating": 220,
    "height_mm": 155,
}
AK400_DESCRIPTION = (
    "Socket support, 220W cooling efficiency rating, and 155mm height from "
    "DeepCool's official specifications."
)


def upgrade() -> None:
    products = sa.table(
        "products",
        sa.column("slug", sa.String()),
        sa.column("specs", sa.JSON()),
        sa.column("description", sa.Text()),
    )
    op.execute(
        products.update()
        .where(products.c.slug == "deepcool-ak400-4-heat-pipes")
        .values(specs=AK400_SPECS, description=AK400_DESCRIPTION)
    )


def downgrade() -> None:
    products = sa.table(
        "products",
        sa.column("slug", sa.String()),
        sa.column("specs", sa.JSON()),
        sa.column("description", sa.Text()),
    )
    op.execute(
        products.update()
        .where(products.c.slug == "deepcool-ak400-4-heat-pipes")
        .values(specs={}, description=None)
    )
