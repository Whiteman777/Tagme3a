"""Export products awaiting first-time manual specification research.

Run from ``backend/``::

    uv run python -m scripts.export_product_spec_research --file research.csv
    uv run python -m scripts.export_product_spec_research --file research.csv --all

The export is a curation queue; it does not fetch product or manufacturer pages.
"""

import argparse
import asyncio
import csv
import json
import sys
from pathlib import Path
from typing import TextIO

from sqlalchemy import select

from app.core.db import AsyncSessionLocal
from app.models.catalog import Product

FIELDS = (
    "product_id",
    "category",
    "brand",
    "model",
    "name",
    "current_specs_json",
    "research_status",
    "source_url",
    "researched_specs_json",
)


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--file", default="-", help="CSV output path, or - for stdout")
    parser.add_argument(
        "--all",
        action="store_true",
        help="include products already marked verified, unavailable or ambiguous",
    )
    return parser.parse_args()


async def _export(writer: csv.DictWriter[str], *, include_all: bool) -> int:
    async with AsyncSessionLocal() as session:
        statement = select(Product).order_by(Product.id)
        if not include_all:
            statement = statement.where(Product.manual_spec_research_status == "pending")
        products = (await session.scalars(statement)).all()

    for product in products:
        writer.writerow(
            {
                "product_id": product.id,
                "category": product.category.value,
                "brand": product.brand,
                "model": product.model,
                "name": product.name,
                "current_specs_json": json.dumps(
                    product.specs or {}, ensure_ascii=False, sort_keys=True
                ),
                "research_status": product.manual_spec_research_status,
                "source_url": product.manual_spec_source_url or "",
                "researched_specs_json": "",
            }
        )
    return len(products)


async def _run(output: TextIO, *, include_all: bool) -> int:
    writer = csv.DictWriter(output, fieldnames=FIELDS)
    writer.writeheader()
    return await _export(writer, include_all=include_all)


def main() -> None:
    args = _parse_args()
    if args.file == "-":
        count = asyncio.run(_run(sys.stdout, include_all=args.all))
    else:
        path = Path(args.file)
        with path.open("w", newline="", encoding="utf-8") as output:
            count = asyncio.run(_run(output, include_all=args.all))
    print(f"Exported {count} product(s) for manual spec research.", file=sys.stderr)


if __name__ == "__main__":
    main()
