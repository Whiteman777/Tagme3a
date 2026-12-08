"""Build a broad curated-SKU CSV from robots-allowed merchant category HTML.

This produces *candidates* for owner review. It never writes to the database and
never asks an AI model to decide compatibility or ranking: categories, specs and
aliases come from deterministic parsing of the same public pages the scrapers
already use.

Run from ``backend/``::

    uv run python -m scripts.build_curated_sku_csv --output data/curated_skus_all.csv
"""

import argparse
import asyncio
import csv
import json
import re
import sys
from collections import Counter, defaultdict
from dataclasses import dataclass
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

import httpx

from app.models.catalog import ProductCategory
from app.scrapers.base import ScraperThrottledError, slugify
from app.scrapers.registry import SCRAPERS
from app.services.matcher import (
    _BRAND_ALIASES,
    infer_category,
    normalize,
    normalized_brand,
)

URL_HINTS: tuple[tuple[str, ProductCategory], ...] = (
    ("prebuilt", ProductCategory.PREBUILT),
    ("desktops-all-in-ones", ProductCategory.PREBUILT),
    ("proccesor", ProductCategory.CPU),
    ("processor", ProductCategory.CPU),
    ("graphic-card", ProductCategory.GPU),
    ("mother-board", ProductCategory.MOTHERBOARD),
    ("motherboard", ProductCategory.MOTHERBOARD),
    ("ram", ProductCategory.RAM),
    ("storage", ProductCategory.STORAGE),
    ("ssd", ProductCategory.STORAGE),
    ("hard-drives", ProductCategory.STORAGE),
    ("power-supply", ProductCategory.PSU),
    ("computer-cases", ProductCategory.CASE),
    ("cases", ProductCategory.CASE),
    ("cooler", ProductCategory.COOLER),
    ("laptop", ProductCategory.LAPTOP),
)

_NVIDIA_GPU_POWER_SOURCE = "https://www.nvidia.com/en-us/geforce/graphics-cards/compare/"
_GPU_POWER_REFERENCES: tuple[tuple[str, int, int, str], ...] = (
    (r"\brtx\s*5090\b", 575, 1000, _NVIDIA_GPU_POWER_SOURCE),
    (r"\brtx\s*5080\b", 360, 850, _NVIDIA_GPU_POWER_SOURCE),
    (r"\brtx\s*5070\s*ti\b", 300, 750, _NVIDIA_GPU_POWER_SOURCE),
    (r"\brtx\s*5070\b", 250, 650, _NVIDIA_GPU_POWER_SOURCE),
    (r"\brtx\s*5060\s*ti\b", 180, 600, _NVIDIA_GPU_POWER_SOURCE),
    (r"\brtx\s*5060\b", 145, 550, _NVIDIA_GPU_POWER_SOURCE),
    (r"\brtx\s*5050\b", 130, 550, _NVIDIA_GPU_POWER_SOURCE),
    (
        r"\brx\s*9070\s*xt\b",
        304,
        750,
        "https://www.amd.com/en/products/graphics/desktops/radeon/9000-series/amd-radeon-rx-9070xt.html",
    ),
    (
        r"\brx\s*9070\b",
        220,
        650,
        "https://www.amd.com/en/products/graphics/desktops/radeon/9000-series/amd-radeon-rx-9070.html",
    ),
    (
        r"\brx\s*9060\s*xt\b",
        160,
        450,
        "https://www.amd.com/en/products/graphics/desktops/radeon/9000-series/amd-radeon-rx-9060xt.html",
    ),
    (r"\brtx\s*3060\s*ti\b", 200, 600, _NVIDIA_GPU_POWER_SOURCE),
    (r"\brtx\s*3060\b", 170, 550, _NVIDIA_GPU_POWER_SOURCE),
)


@dataclass(frozen=True)
class Sample:
    merchant: str
    title: str
    url: str
    brand: str = ""
    image_url: str = ""
    price_egp: str = ""
    in_stock: bool = True


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, help="destination CSV path")
    parser.add_argument(
        "--min-count",
        type=int,
        default=1,
        help="minimum repeated listings before a title becomes a candidate",
    )
    parser.add_argument(
        "--limit-per-category",
        type=int,
        default=0,
        help="maximum candidate rows per product category (0 = all)",
    )
    parser.add_argument(
        "--merchants",
        nargs="*",
        help="only these adapter keys (defaults to all registered adapters)",
    )
    return parser.parse_args()


def category_from_url(url: str) -> ProductCategory | None:
    path = urlparse(url).path.casefold()
    for hint, category in URL_HINTS:
        if hint in path:
            return category
    return None


def choose_category(samples: list[Sample]) -> ProductCategory | None:
    """Prefer the product title; use collection URLs only as a fallback/vote.

    A laptop can appear on a GPU search page and a bundle can appear on a CPU
    collection page, so the first URL hint used to misclassify those groups.
    Title votes are deterministic and more specific.
    """
    title_votes = Counter(
        inferred
        for sample in samples
        if (inferred := infer_category(sample.title)) is not None
    )
    if title_votes:
        highest = max(title_votes.values())
        winners = [category for category, count in title_votes.items() if count == highest]
        if len(winners) == 1:
            return winners[0]
        url_votes = Counter(
            hinted
            for sample in samples
            if (hinted := category_from_url(sample.url)) is not None
        )
        return max(winners, key=lambda category: (url_votes[category], title_votes[category]))

    url_votes = Counter(
        hinted
        for sample in samples
        if (hinted := category_from_url(sample.url)) is not None
    )
    return url_votes.most_common(1)[0][0] if url_votes else None


def _match(pattern: str, text: str, *, group: int = 1) -> str | None:
    found = re.search(pattern, text)
    return found.group(group) if found else None


def _form_factor(value: str) -> str | None:
    found = re.search(r"\b(mini itx|micro atx|matx|eatx|atx)\b", value)
    if not found:
        return None
    raw = found.group(1)
    return "MATX" if raw in ("micro atx", "matx") else raw.upper()


def _socket(value: str) -> str | None:
    found = re.search(r"\b(am5|am4|lga\s?(?:1700|1851))\b", value)
    return found.group(1).replace(" ", "").upper() if found else None


def _gpu_reference_specs(value: str) -> dict[str, Any]:
    reference: tuple[int, int, str] | None = None
    rtx_3050 = re.search(r"\brtx\s*3050\b", value)
    if rtx_3050:
        vram = _match(r"\b(6|8)\s*g(?:b)?\b", value)
        if vram == "6":
            reference = (
                70,
                300,
                _NVIDIA_GPU_POWER_SOURCE,
            )
        elif vram == "8":
            reference = (
                130,
                550,
                _NVIDIA_GPU_POWER_SOURCE,
            )
    else:
        for pattern, tdp_w, minimum_psu_w, source in _GPU_POWER_REFERENCES:
            if re.search(pattern, value):
                reference = (tdp_w, minimum_psu_w, source)
                break

    if reference is None:
        return {}
    tdp_w, minimum_psu_w, source = reference
    return {
        "tdp_reference_w": tdp_w,
        "minimum_psu_w": minimum_psu_w,
        "power_reference_source": source,
    }


def specs_for(category: ProductCategory, text: str) -> dict[str, Any]:
    """Deterministically extract price-relevant specs from a merchant title."""
    value = normalize(text)
    specs: dict[str, Any] = {}

    if category is ProductCategory.CPU:
        socket = _socket(value)
        cores = _match(r"\b(\d{1,2})\s*(?:core|cores)\b", value)
        tdp = _match(r"\b(\d{2,3})\s*w\b", value)
        if socket:
            specs["socket"] = socket
        if cores:
            specs["cores"] = int(cores)
        if tdp:
            specs["tdp"] = int(tdp)

    elif category is ProductCategory.GPU:
        vram = _match(r"\b(\d{1,2})\s*g(?:b)?\b", value)
        tdp = _match(r"\b(\d{2,3})\s*w\b", value)
        # PSU recommendations often appear in GPU listing titles and can be
        # mistaken for card draw (for example, "RX 9070 XT ... 750W PSU").
        tdp_w = int(tdp) if tdp and int(tdp) <= 500 else None
        if vram:
            specs["vram"] = f"{vram}GB"
        if tdp_w is not None:
            specs["tdp"] = tdp_w
        reference = _gpu_reference_specs(value)
        if reference:
            if tdp_w is None:
                specs["tdp_reference_w"] = reference["tdp_reference_w"]
            specs["minimum_psu_w"] = reference["minimum_psu_w"]
            specs["power_reference_source"] = reference["power_reference_source"]

    elif category is ProductCategory.MOTHERBOARD:
        socket = _socket(value)
        chipset = _match(r"\b(b550|b650|b760|b850|x670|x870|z690|z790|z890)\w*\b", value)
        if socket is None and chipset:
            socket = {
                "b550": "AM4",
                "b650": "AM5",
                "b760": "LGA1700",
                "b850": "AM5",
                "x670": "AM5",
                "x870": "AM5",
                "z690": "LGA1700",
                "z790": "LGA1700",
                "z890": "LGA1851",
            }.get(chipset.lower())
        if socket:
            specs["socket"] = socket
        if chipset:
            specs["chipset"] = chipset.upper()
        if "ddr5" in value or re.search(r"\bd5\b", value):
            specs["memory"] = "DDR5"
        elif "ddr4" in value or re.search(r"\bd4\b", value):
            specs["memory"] = "DDR4"
        form = _form_factor(value)
        if form:
            specs["form_factor"] = form

    elif category is ProductCategory.RAM:
        capacity = _match(r"\b(\d{1,3})\s*gb\b", value)
        speed = _match(r"\b(\d{4,5})\b", value)
        if capacity:
            specs["capacity_gb"] = int(capacity)
        if speed and ("ddr4" in value or "ddr5" in value):
            specs["speed"] = int(speed)
        if "ddr5" in value:
            specs["type"] = "DDR5"
        elif "ddr4" in value:
            specs["type"] = "DDR4"

    elif category is ProductCategory.PSU:
        wattage = _match(r"\b(\d{3,4})\s*w\b", value)
        efficiency = _match(r"\b(gold|bronze|platinum|silver)\b", value)
        if wattage:
            specs["wattage"] = int(wattage)
        if efficiency:
            specs["efficiency"] = efficiency.capitalize()

    elif category is ProductCategory.STORAGE:
        terabytes = _match(r"\b(\d{1,2})\s*tb\b", value)
        gigabytes = _match(r"\b(\d{3,5})\s*gb\b", value)
        if terabytes:
            specs["capacity_gb"] = int(terabytes) * 1024
        elif gigabytes:
            specs["capacity_gb"] = int(gigabytes)
        if "nvme" in value or "m 2" in value:
            specs["interface"] = "NVMe"

    elif category in (ProductCategory.LAPTOP, ProductCategory.PREBUILT):
        cpu = _match(
            r"\b((?:intel\s+)?core\s+(?:ultra\s+)?(?:i[3579]|[3579])\s*[-]?\s*[a-z0-9-]*"
            r"|(?:amd\s+)?ryzen\s+[3579]\s+[a-z0-9-]+"
            r"|apple\s+m[1-4](?:\s+(?:pro|max))?)\b",
            value,
        )
        gpu = _match(r"\b(rtx\s?\d{3,4}\w*|rx\s?\d{3,4}\w*)\b", value)
        ram = _match(
            r"\b(\d{1,3})\s*gb\s*(?:ddr[345x]?|lpddr[345x]?|ram|memory)\b",
            value,
        )
        if ram is None:
            capacities = re.findall(r"\b(\d{1,3})\s*gb\b", value)
            ram = next((capacity for capacity in capacities if int(capacity) <= 128), None)
        storage = re.search(
            r"\b(\d{3,5})\s*gb\b(?=[^,;]{0,24}\b(?:ssd|nvme|hdd|storage)\b)"
            r"|\b(\d{1,2})\s*tb\b(?=[^,;]{0,24}\b(?:ssd|nvme|hdd|storage)\b)",
            value,
        )
        screen = _match(
            r"((?:fhd|qhd|wqhd|uhd|4k)(?:[^,;]{0,12}\b\d{2,3}\s*hz\b)?"
            r"|\b\d{2,3}\s*hz\b)",
            value,
        )
        if cpu:
            specs["cpu"] = cpu.strip()
        if gpu:
            specs["gpu"] = gpu.upper()
        if ram:
            specs["ram"] = f"{ram}GB"
        if storage:
            capacity = storage.group(1)
            specs["storage_gb"] = (
                int(capacity) if capacity else int(storage.group(2)) * 1024
            )
        if screen:
            specs["screen"] = screen.strip()

    elif category is ProductCategory.CASE:
        form = _form_factor(value)
        if form:
            specs["form_factor"] = form

    elif category is ProductCategory.COOLER:
        if "aio" in value or "liquid" in value:
            specs["type"] = "AIO"
        elif "air" in value:
            specs["type"] = "Air"
        supported_sockets: list[str] = []
        raw_value = text.casefold()
        lga_match = re.search(
            r"\blga\s*(1150|1151|1155|1156|1200|1366|1700|1851)"
            r"(?:\s*/\s*(1150|1151|1155|1156|1200|1366|1700|1851))*",
            raw_value,
        )
        if lga_match:
            supported_sockets.extend(
                f"LGA{match.group(1)}"
                for match in re.finditer(
                    r"(?:\blga\s*|/)\s*(1150|1151|1155|1156|1200|1366|1700|1851)\b",
                    lga_match.group(),
                )
            )
        supported_sockets.extend(
            socket.upper()
            for socket in re.findall(r"\b(?:am[2-5]|tr4|strx4|str5)\b", value)
        )
        if supported_sockets:
            specs["sockets"] = ",".join(dict.fromkeys(supported_sockets))

    return specs


_NON_BRANDS = frozenset(
    {
        "bundle", "case", "combo", "cooler", "cpu", "desktop", "fan", "generic",
        "gpu", "graphics", "hdd", "laptop", "memory", "motherboard", "n a", "na",
        "oem", "pc", "power supply", "processor", "ram", "ssd", "unknown",
    }
)
_BRAND_DISPLAY_NAMES = {
    "adata": "ADATA",
    "amd": "AMD",
    "apc": "APC",
    "aerocool": "AeroCool",
    "arctic": "ARCTIC",
    "asrock": "ASRock",
    "asus": "ASUS",
    "be quiet": "be quiet!",
    "g skill": "G.Skill",
    "gigabyte": "Gigabyte",
    "hp": "HP",
    "lian li": "Lian Li",
    "lg": "LG",
    "msi": "MSI",
    "nzxt": "NZXT",
    "nvidia": "NVIDIA",
    "powercolor": "PowerColor",
    "wd": "WD",
    "wd black": "WD Black",
    "xpg": "XPG",
}


def _brand_from_prefix(title: str) -> str:
    text = re.sub(r"^(?:bundle|combo)\s+", "", title.strip(), flags=re.IGNORECASE)
    for raw in sorted(_BRAND_ALIASES, key=len, reverse=True):
        if re.match(rf"^{re.escape(raw)}\b", text, flags=re.IGNORECASE):
            return normalized_brand(raw)
    first = text.split()[0] if text.split() else ""
    return normalized_brand(first)


def _clean_brand(samples: list[Sample]) -> str:
    hints = [
        normalized_brand(sample.brand)
        for sample in samples
        if sample.brand and normalized_brand(sample.brand) not in _NON_BRANDS
    ]
    if hints:
        brand = Counter(hints).most_common(1)[0][0]
    else:
        candidates = [_brand_from_prefix(sample.title) for sample in samples]
        candidates = [
            value
            for value in candidates
            if value and len(value) >= 2 and value not in _NON_BRANDS
        ]
        brand = Counter(candidates).most_common(1)[0][0] if candidates else "Unknown"
    return _BRAND_DISPLAY_NAMES.get(brand, brand.title())


def _clean_model(brand: str, title: str) -> str:
    stripped = re.sub(rf"^{re.escape(brand)}\b", "", title, flags=re.IGNORECASE).strip()
    return (stripped or title)[:255]


def _slug(brand: str, model: str, used: set[str]) -> str:
    base = slugify(f"{brand} {model}")[:90].strip("-") or "curated-sku"
    candidate = base
    suffix = 2
    while candidate in used:
        candidate = f"{base}-{suffix}"
        suffix += 1
    used.add(candidate)
    return candidate


def build_rows(
    groups: dict[str, list[Sample]],
    *,
    min_count: int,
    limit_per_category: int,
) -> list[dict[str, Any]]:
    by_category: dict[ProductCategory, list[dict[str, Any]]] = defaultdict(list)
    used_slugs: set[str] = set()

    for normalized_title, samples in groups.items():
        if len(samples) < min_count:
            continue
        category = choose_category(samples)
        if category is None:
            continue

        brand = _clean_brand(samples)
        model = _clean_model(brand, samples[0].title)
        aliases = list(dict.fromkeys(sample.title for sample in samples))[:12]
        by_category[category].append(
            {
                "slug": _slug(brand, model, used_slugs),
                "category": category.value,
                "brand": brand,
                "model": model,
                "name": samples[0].title[:400],
                "name_ar": "",
                "description": "",
                "image_url": next(
                    (sample.image_url for sample in samples if sample.image_url),
                    "",
                ),
                "source_listings": json.dumps(
                    [
                        {
                            "merchant": sample.merchant,
                            "url": sample.url,
                            "price_egp": sample.price_egp,
                            "in_stock": sample.in_stock,
                        }
                        for sample in samples
                    ],
                    ensure_ascii=False,
                ),
                "specs_json": specs_for(category, " ".join(aliases)),
                "aliases": "|".join(aliases),
                "count": len(samples),
                "_normalized_title": normalized_title,
            }
        )

    rows: list[dict[str, Any]] = []
    for category in sorted(by_category, key=lambda item: item.value):
        candidates = sorted(
            by_category[category], key=lambda row: (-row["count"], row["_normalized_title"])
        )
        rows.extend(candidates[:limit_per_category] if limit_per_category > 0 else candidates)
    return rows


async def collect_samples(merchant_keys: list[str] | None) -> tuple[list[Sample], int]:
    keys = merchant_keys or sorted(SCRAPERS)
    samples: list[Sample] = []
    pages = 0
    async with httpx.AsyncClient(timeout=20.0, follow_redirects=True) as client:
        for key in keys:
            scraper_class = SCRAPERS[key.casefold()]
            scraper = scraper_class(delay=1.0, timeout=20.0, max_retries=1)
            seen_pages: set[str] = set()
            throttled = False
            for seed in scraper.listing_urls():
                queue = [seed]
                while queue:
                    url = queue.pop(0)
                    if url in seen_pages:
                        continue
                    seen_pages.add(url)
                    try:
                        fetched = await scraper.fetch(url, client)
                    except ScraperThrottledError as exc:
                        print(f"pause {key} after throttle at {url}: {exc}", file=sys.stderr)
                        throttled = True
                        break
                    except Exception as exc:  # noqa: BLE001 - one page must not stop curation
                        print(f"skip {url}: {exc}", file=sys.stderr)
                        continue
                    pages += 1
                    listings = scraper.parse(fetched.html, url=fetched.url)
                    samples.extend(
                        Sample(
                            key,
                            listing.title,
                            listing.url,
                            listing.brand or "",
                            listing.image_url or "",
                            str(listing.price_egp),
                            listing.in_stock,
                        )
                        for listing in listings
                    )
                    queue.extend(scraper.additional_pages(fetched.html, url=fetched.url))
                if throttled:
                    break
            print(f"{key}: {len(seen_pages)} pages", file=sys.stderr)
    return samples, pages


async def _async_main(args: argparse.Namespace) -> None:
    samples, pages = await collect_samples(args.merchants)
    groups: dict[str, list[Sample]] = defaultdict(list)
    for sample in samples:
        groups[normalize(sample.title)].append(sample)

    rows = build_rows(
        groups,
        min_count=args.min_count,
        limit_per_category=args.limit_per_category,
    )
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    fieldnames = [
        "slug", "category", "brand", "model", "name", "name_ar",
        "description", "image_url", "specs_json", "aliases", "source_listings",
    ]
    with output.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()
        for row in rows:
            writer.writerow({**row, "specs_json": json.dumps(row["specs_json"])})

    counts = Counter(row["category"] for row in rows)
    print(
        f"pages={pages} listings={len(samples)} groups={len(groups)} "
        f"rows={len(rows)} output={output}",
        file=sys.stderr,
    )
    summary = ", ".join(f"{key}={value}" for key, value in sorted(counts.items()))
    print(f"category counts: {summary}", file=sys.stderr)


def main() -> None:
    asyncio.run(_async_main(_parse_args()))


if __name__ == "__main__":
    main()
