"""Import reviewed, official-source product specifications.

Run from ``backend/``::

    uv run python -m scripts.import_product_spec_research --file research.csv --dry-run
    uv run python -m scripts.import_product_spec_research --file research.csv

Only this explicit curation command writes manufacturer-sourced specifications.
It does not change the price crawler's listing/category-only scope.
"""

import argparse
import asyncio
import csv
import io
import json
import re
import sys
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

from sqlalchemy import select

from app.core.db import AsyncSessionLocal
from app.models.catalog import Product
from app.scrapers.product_specs import is_official_manufacturer_url

_STATUSES = {"verified", "unavailable", "ambiguous"}
_REQUIRED_COLUMNS = ("product_id", "research_status", "source_url", "researched_specs_json")


class ProductSpecResearchImportError(ValueError):
    """Raised when a manual spec-research CSV is invalid."""


@dataclass(frozen=True)
class ProductSpecResearchRow:
    product_id: int
    status: str
    source_url: str | None
    specs: dict[str, Any]


def parse_research_csv(csv_text: str) -> list[ProductSpecResearchRow]:
    reader = csv.DictReader(io.StringIO(csv_text))
    if reader.fieldnames is None:
        raise ProductSpecResearchImportError("CSV has no header row")
    missing = [field for field in _REQUIRED_COLUMNS if field not in reader.fieldnames]
    if missing:
        raise ProductSpecResearchImportError(
            f"CSV is missing required columns: {', '.join(missing)}"
        )

    rows: list[ProductSpecResearchRow] = []
    seen_ids: set[int] = set()
    for line_number, row in enumerate(reader, start=2):
        try:
            product_id = int((row.get("product_id") or "").strip())
            if product_id <= 0:
                raise ValueError("product_id must be positive")
            if product_id in seen_ids:
                raise ValueError(f"duplicate product_id {product_id}")

            status = (row.get("research_status") or "").strip().casefold()
            if status not in _STATUSES:
                raise ValueError(f"research_status must be one of {sorted(_STATUSES)}")

            source_url = (row.get("source_url") or "").strip() or None
            raw_specs = (row.get("researched_specs_json") or "").strip()
            specs = json.loads(raw_specs) if raw_specs else {}
            if not isinstance(specs, dict) or any(
                not isinstance(key, str) or not key.strip() for key in specs
            ):
                raise ValueError("researched_specs_json must be a JSON object with string keys")
            if status == "verified" and (source_url is None or not specs):
                raise ValueError("verified rows require source_url and non-empty specs")
            if status != "verified" and specs:
                raise ValueError("only verified rows may include researched specs")
            if any(value in (None, "") for value in specs.values()):
                raise ValueError("researched specs cannot contain empty values")

            seen_ids.add(product_id)
            rows.append(
                ProductSpecResearchRow(
                    product_id=product_id,
                    status=status,
                    source_url=source_url,
                    specs=specs,
                )
            )
        except (json.JSONDecodeError, TypeError, ValueError) as exc:
            raise ProductSpecResearchImportError(f"line {line_number}: {exc}") from exc

    return rows


async def import_research_rows(
    rows: list[ProductSpecResearchRow], *, dry_run: bool
) -> dict[str, int]:
    counts = {"verified": 0, "unavailable": 0, "ambiguous": 0}
    async with AsyncSessionLocal() as session:
        products: list[tuple[Product, ProductSpecResearchRow]] = []
        for row in rows:
            product = await session.scalar(select(Product).where(Product.id == row.product_id))
            if product is None:
                raise ProductSpecResearchImportError(f"product_id {row.product_id} does not exist")
            if row.source_url and not is_official_manufacturer_url(row.source_url, product.brand):
                raise ProductSpecResearchImportError(
                    f"product_id {row.product_id} source is not an allowed official "
                    f"{product.brand} URL"
                )
            if row.status == "verified" and not row.source_url:
                raise ProductSpecResearchImportError(
                    f"product_id {row.product_id} requires an official source URL"
                )
            if row.status == "verified" and not _source_matches_model(
                row.source_url or "", product.model
            ):
                raise ProductSpecResearchImportError(
                    f"product_id {row.product_id} source URL does not identify "
                    f"model {product.model!r}"
                )
            products.append((product, row))
            counts[row.status] += 1

        if dry_run:
            return counts

        researched_at = datetime.now(UTC)
        for product, row in products:
            if row.status == "verified":
                product.specs = {**(product.specs or {}), **row.specs}
            product.manual_spec_research_status = row.status
            product.manual_spec_researched_at = researched_at
            product.manual_spec_source_url = row.source_url
        await session.commit()
    return counts


def _source_matches_model(url: str, model: str) -> bool:
    normalized_model = model.casefold()
    model_identity = re.split(r"[–—,;(\[]", normalized_model, maxsplit=1)[0]
    parsed_url = urlparse(url)
    path = re.sub(r"[^a-z0-9]", "", f"{parsed_url.path}{parsed_url.query}".casefold())
    model_skus = (
        re.sub(r"[^a-z0-9]", "", token)
        for token in re.findall(r"[a-z0-9]+(?:[-_][a-z0-9]+)*", normalized_model)
    )
    if any(
        len(sku) >= 8
        and any(character.isalpha() for character in sku)
        and any(character.isdigit() for character in sku)
        and sku in path
        for sku in model_skus
    ):
        return True
    if len(model_identity) >= 6 and re.sub(r"[^a-z0-9]", "", model_identity) in path:
        return True
    tokens = re.findall(r"[a-z0-9]+(?:[-_][a-z0-9]+)*", model_identity)
    if (parsed_url.hostname or "").casefold().endswith("antec.com"):
        model_colors = set(re.findall(r"\b(?:black|white)\b", normalized_model))
        if "white" in model_colors and "white" not in path:
            return False
        if "black" in model_colors and "white" in path:
            return False
    for end in range(2, min(len(tokens), 6) + 1):
        prefix = "".join(re.sub(r"[^a-z0-9]", "", token) for token in tokens[:end])
        if len(prefix) >= 6 and prefix in path:
            return True
    for index, token in enumerate(tokens[:-1]):
        prefix = re.sub(r"[^a-z0-9]", "", token)
        number = re.sub(r"[^a-z0-9]", "", tokens[index + 1])
        if (
            number.endswith("mm")
            and number[:-2].isdigit()
            and len(prefix) >= 3
            and f"{prefix}{number[:-2]}" in path
        ):
            return True
    for index, token in enumerate(tokens):
        compact = re.sub(r"[^a-z0-9]", "", token)
        code = re.fullmatch(r"([a-z]{2,})(\d{2,})", compact)
        if code and code.group(1) in path and code.group(2) in path:
            return True
        if index and compact.isdigit() and len(compact) == 2:
            prefix = re.sub(r"[^a-z0-9]", "", tokens[index - 1])
            if len(prefix) >= 3 and f"{prefix}{compact}" in path:
                return True
        if compact in path and (
            (len(compact) >= 3 and any(character.isdigit() for character in compact))
            or (
                index == 0
                and len(compact) == 2
                and any(character.isdigit() for character in compact)
                and any(character.isalpha() for character in compact)
            )
        ):
            return True
        if re.fullmatch(r"i[3579][-_]\d[a-z0-9]*", token):
            model_number = re.split(r"[-_]", token, maxsplit=1)[1]
            if model_number in path:
                return True
        wattage = re.fullmatch(r"(\d+)w", token)
        if wattage:
            prefix_tokens = tokens[:index]
            if prefix_tokens and prefix_tokens[0] == "asus":
                prefix_tokens = prefix_tokens[1:]
            prefix = "".join(re.sub(r"[^a-z0-9]", "", part) for part in prefix_tokens)
            if prefix and prefix in path and wattage.group(1) in path:
                return True
            if prefix and f"{wattage.group(1)}g" in path and prefix in path:
                return True
    return False


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--file", required=True, help="reviewed CSV file, or - for stdin")
    parser.add_argument("--dry-run", action="store_true", help="validate without database writes")
    return parser.parse_args()


def main() -> None:
    args = _parse_args()
    csv_text = sys.stdin.read() if args.file == "-" else Path(args.file).read_text(encoding="utf-8")
    try:
        rows = parse_research_csv(csv_text)
        if not rows:
            raise ProductSpecResearchImportError("CSV contains no product rows")
        counts = asyncio.run(import_research_rows(rows, dry_run=args.dry_run))
    except ProductSpecResearchImportError as exc:
        raise SystemExit(f"invalid product-spec research CSV: {exc}") from exc
    print(json.dumps({"rows": len(rows), **counts, "dry_run": args.dry_run}, indent=2))


if __name__ == "__main__":
    main()
