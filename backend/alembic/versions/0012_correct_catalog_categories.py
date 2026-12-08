"""correct confirmed catalog category mistakes

Revision ID: 0012
Revises: 0011
Create Date: 2026-12-08
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0012"
down_revision: str | None = "0011"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

SAMSUNG_SSD_SLUG = (
    "samsung-9100-pro-1tb-pcie-5-0-nvme-ssd-up-to-14-700mb-s-read-13-300mb-s-write-v-nand-tlc-1"
)
CORRECTED_CATEGORIES = {
    SAMSUNG_SSD_SLUG: "storage",
    (
        "hp-15-fd1062ne-ultra-7-155h-16c-22t-intel-arc-8gb-ddr5-5600hz-512g-nvme-gen4-15-6-inch-fhd"
    ): "laptop",
    (
        "dell-pro-14-intel-core-5-120u-integrated-intel-graphics-8gb-lpddr5x-memory-512gb-pcie-nvme"
    ): "laptop",
    (
        "asus-zenbook-a14-ux3407na-qd15cw-snapdragon-x2-elite-x2e88100-qualcomm-adreno-16gb-lpddr5x"
    ): "laptop",
}


def _update_catalog(*, downgrade: bool) -> None:
    connection = op.get_bind()
    products = sa.table(
        "products",
        sa.column("id", sa.Integer),
        sa.column("slug", sa.String),
        sa.column("category", sa.String),
        sa.column("specs", sa.JSON),
    )
    staging = sa.table(
        "staging_listings",
        sa.column("product_id", sa.Integer),
        sa.column("category", sa.String),
    )
    rows = connection.execute(
        sa.select(products.c.id, products.c.slug, products.c.specs).where(
            products.c.slug.in_(CORRECTED_CATEGORIES)
        )
    ).mappings()

    for row in rows:
        category = "ram" if downgrade else CORRECTED_CATEGORIES[row["slug"]]
        values: dict[str, object] = {"category": category}
        if row["slug"] == SAMSUNG_SSD_SLUG:
            specs = dict(row["specs"] or {})
            if downgrade:
                specs.update({"capacity_gb": 1, "type": "DDR4"})
                specs.pop("interface", None)
            else:
                specs.pop("type", None)
                specs["capacity_gb"] = 1000
                specs["interface"] = "NVMe"
            values["specs"] = specs

        connection.execute(products.update().where(products.c.id == row["id"]).values(**values))
        connection.execute(
            staging.update().where(staging.c.product_id == row["id"]).values(category=category)
        )


def upgrade() -> None:
    _update_catalog(downgrade=False)


def downgrade() -> None:
    _update_catalog(downgrade=True)
