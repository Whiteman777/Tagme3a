"""Tests for deterministic SKU candidate generation."""

from typing import Any

import pytest

from app.models.catalog import ProductCategory
from app.scrapers.base import ScraperThrottledError
from app.services.matcher import infer_category
from scripts import build_curated_sku_csv
from scripts.build_curated_sku_csv import (
    Sample,
    _brand_from_prefix,
    _clean_brand,
    build_rows,
    category_from_url,
    choose_category,
    collect_samples,
    specs_for,
)


def test_category_from_compumarts_collection_url() -> None:
    assert (
        category_from_url("https://www.compumarts.com/collections/pc-parts-proccesor?page=1")
        is ProductCategory.CPU
    )
    assert (
        category_from_url("https://www.compumarts.com/collections/prebuilt-desktop-pcs")
        is ProductCategory.PREBUILT
    )
    assert (
        category_from_url("https://2b.com.eg/en/computers/desktops-all-in-ones.html")
        is ProductCategory.PREBUILT
    )


def test_specs_are_deterministic_and_price_relevant() -> None:
    assert specs_for(
        ProductCategory.CPU,
        "AMD Ryzen 5 7600 AM5 6 Cores 65W TDP",
    ) == {
        "socket": "AM5",
        "cores": 6,
        "tdp": 65,
    }
    assert specs_for(
        ProductCategory.CPU,
        "Intel Core i9-14900K LGA1700 125W base power",
    ) == {
        "socket": "LGA1700",
        "tdp": 125,
    }
    assert specs_for(ProductCategory.RAM, "Corsair Vengeance 32GB DDR5 6000") == {
        "capacity_gb": 32,
        "speed": 6000,
        "type": "DDR5",
    }
    assert specs_for(ProductCategory.PSU, "Seasonic Focus GX-750 750W Gold") == {
        "wattage": 750,
        "efficiency": "Gold",
    }
    assert specs_for(ProductCategory.STORAGE, "WD SN770 1TB NVMe") == {
        "capacity_gb": 1024,
        "interface": "NVMe",
    }
    assert specs_for(
        ProductCategory.MOTHERBOARD, "MSI PRO B860M-E LGA 1851 DDR5 mATX Motherboard"
    ) == {
        "socket": "LGA1851",
        "memory": "DDR5",
        "form_factor": "MATX",
    }
    assert specs_for(
        ProductCategory.MOTHERBOARD, "ASUS PRIME B650M-A II-CSM Micro-ATX DDR5 Motherboard"
    ) == {
        "socket": "AM5",
        "chipset": "B650",
        "memory": "DDR5",
        "form_factor": "MATX",
    }
    assert specs_for(
        ProductCategory.MOTHERBOARD, "ASUS PRIME B760-PLUS D4 ATX Motherboard"
    ) == {
        "socket": "LGA1700",
        "chipset": "B760",
        "memory": "DDR4",
        "form_factor": "ATX",
    }


def test_gpu_reference_power_is_variant_aware_and_sourced() -> None:
    assert specs_for(ProductCategory.GPU, "ASUS Dual GeForce RTX 3050 8GB GDDR6 Graphics Card") == {
        "vram": "8GB",
        "tdp_reference_w": 130,
        "minimum_psu_w": 550,
        "power_reference_source": "https://www.nvidia.com/en-us/geforce/graphics-cards/compare/",
    }
    assert (
        specs_for(ProductCategory.GPU, "ASUS Dual GeForce RTX 3060 12GB Graphics Card")[
            "tdp_reference_w"
        ]
        == 170
    )
    assert (
        specs_for(ProductCategory.GPU, "ASUS RTX 5060 Ti 16GB Graphics Card")["minimum_psu_w"]
        == 600
    )
    assert (
        specs_for(ProductCategory.GPU, "AMD Radeon RX 9070 XT 16GB Graphics Card")[
            "tdp_reference_w"
        ]
        == 304
    )
    assert specs_for(ProductCategory.GPU, "ASUS RTX 4070 12GB Graphics Card") == {"vram": "12GB"}
    assert specs_for(
        ProductCategory.GPU,
        "ASUS Radeon RX 9070 XT 16GB Graphics Card, 750W PSU",
    ) == {
        "vram": "16GB",
        "tdp_reference_w": 304,
        "minimum_psu_w": 750,
        "power_reference_source": (
            "https://www.amd.com/en/products/graphics/desktops/radeon/9000-series/"
            "amd-radeon-rx-9070xt.html"
        ),
    }


def test_laptop_specs_keep_ram_distinct_from_storage() -> None:
    assert specs_for(
        ProductCategory.LAPTOP,
        "ASUS TUF A15 AMD Ryzen 7 7735HS RTX 4060 8GB 16GB DDR5 1TB SSD 15.6 FHD 144Hz",
    ) == {
        "cpu": "amd ryzen 7 7735hs",
        "gpu": "RTX 4060",
        "ram": "16GB",
        "storage_gb": 1024,
        "screen": "fhd 144hz",
    }


def test_cooler_specs_extract_supported_sockets() -> None:
    assert specs_for(
        ProductCategory.COOLER,
        "AIO CPU Cooler compatible with Intel LGA1851/1700 and AMD AM5/AM4",
    ) == {
        "type": "AIO",
        "sockets": "LGA1851,LGA1700,AM5,AM4",
    }


def test_laptops_are_not_misclassified_as_gpus() -> None:
    assert (
        infer_category("ASUS TUF Gaming A16 FA608UHI - AMD Ryzen 7 - NVIDIA GeForce RTX 5050 8GB")
        is ProductCategory.LAPTOP
    )
    assert (
        infer_category(
            "TUF F16-FX610JH-TU657W - Intel Core i7-14650HX - NVIDIA GeForce RTX 5050 8GB"
        )
        is ProductCategory.LAPTOP
    )
    assert (
        infer_category("ASUS ROG G700TF Gaming Desktop - RTX 5070 - 32GB DDR5")
        is ProductCategory.PREBUILT
    )
    assert (
        infer_category("Bundle AMD Ryzen 5 5600 - ASUS PRIME B550M-K - ASUS Dual GeForce RTX 5050")
        is None
    )
    assert (
        infer_category("GIGABYTE C201 P Mid-Tower Case with GPU Clearance") is ProductCategory.CASE
    )
    assert infer_category("DEEPCOOL AK400 4 Heat Pipes CPU Cooler") is ProductCategory.COOLER
    assert (
        infer_category("ASUS A31 PLUS Case, supports 165mm CPU cooler and 380mm GPU")
        is ProductCategory.CASE
    )
    assert (
        infer_category(
            "ASUS ProArt Z890-Creator WiFi Z890 LGA1851 Intel Core Ultra Processor Ready"
        )
        is ProductCategory.MOTHERBOARD
    )
    assert (
        infer_category("Dell Vostro 15 3530 Intel Core i5 8GB DDR4 512GB SSD")
        is ProductCategory.LAPTOP
    )
    assert (
        infer_category("Acer Predator Vesta II 16GB DDR5 6000MHz Desktop RAM")
        is ProductCategory.RAM
    )
    assert infer_category("AMD Ryzen 9 9950X Desktop CPU, 16 Cores, AM5") is ProductCategory.CPU
    assert infer_category("Antec VX310 Mid Tower Case & PSU Combo") is ProductCategory.CASE
    assert (
        infer_category("G.SKILL DDR4 RAM 16GB Desktop Computer Memory UDIMM") is ProductCategory.RAM
    )
    assert (
        infer_category("Crucial E100 1TB NVMe SSD for Laptops & Desktops")
        is ProductCategory.STORAGE
    )
    assert (
        infer_category("ASUS Prime X870-P AMD Ryzen Socket AM5 ATX Desktop Motherboard")
        is ProductCategory.MOTHERBOARD
    )
    assert (
        infer_category("ASUS TUF Gaming Desktop - Core i5 - RTX 5060 - 16GB RAM")
        is ProductCategory.PREBUILT
    )
    assert (
        infer_category("KLEVV Bolt X DDR4 16GB Gaming Desktop RAM Memory DIMM")
        is ProductCategory.RAM
    )
    assert (
        infer_category("MSI RTX 5060 Ti Graphics Card 16GB Desktop PC GPU") is ProductCategory.GPU
    )


def test_multiword_brand_prefix_is_detected() -> None:
    assert _brand_from_prefix("Cooler Master CMP 510 ATX Mid-Tower") == "cooler master"
    assert _brand_from_prefix("Bundle AMD Ryzen 5 5600 Tray") == "amd"


def test_title_votes_override_misleading_url_hint() -> None:
    laptop_on_gpu_page = Sample(
        "compumarts",
        "ASUS Vivobook Go 15 - Ryzen 5 - 8GB DDR5 - WIN11",
        "https://www.compumarts.com/collections/pc-parts-graphic-card?page=1",
    )
    assert choose_category([laptop_on_gpu_page]) is ProductCategory.LAPTOP


def test_build_rows_groups_aliases_and_limits_categories() -> None:
    groups = {
        "rtx 4070 ti super": [
            Sample(
                "compumarts",
                "MSI RTX 4070 Ti SUPER Ventus",
                "https://m.test/g",
                image_url="https://m.test/4070.jpg",
            ),
            Sample(
                "sigma",
                "MSI RTX 4070 Ti SUPER",
                "https://s.test/g",
                image_url="https://s.test/4070.jpg",
            ),
        ],
        "rtx 4060": [
            Sample("compumarts", "Gigabyte RTX 4060 Windforce", "https://m.test/g2"),
        ],
    }

    limited = build_rows(groups, min_count=1, limit_per_category=1)
    assert len(limited) == 1
    assert limited[0]["category"] == "gpu"
    assert limited[0]["brand"] == "MSI"
    assert limited[0]["count"] == 2
    assert "MSI RTX 4070 Ti SUPER" in limited[0]["aliases"]
    assert limited[0]["image_url"] == "https://m.test/4070.jpg"

    all_rows = build_rows(groups, min_count=1, limit_per_category=0)
    assert len(all_rows) == 2


def test_generic_listing_brand_hint_does_not_hide_product_brand() -> None:
    sample = Sample(
        "sigma",
        "Cooler Master Hyper 212 Halo Black CPU Air Cooler",
        "https://sigma.test/cooler",
        brand="Cooler",
    )
    assert _clean_brand([sample]) == "Cooler Master"


async def test_curation_stops_merchant_queue_after_throttle(
monkeypatch: pytest.MonkeyPatch,
) -> None:
    attempted: list[str] = []
    urls = [
        "https://www.compumarts.com/collections/cpu?page=1",
        "https://www.compumarts.com/collections/gpu?page=1",
    ]

    class ThrottledScraper:
        def __init__(self, **_kwargs) -> None:
            pass

        def listing_urls(self) -> list[str]:
            return urls

        async def fetch(self, url: str, _client: Any) -> None:
            attempted.append(url)
            raise ScraperThrottledError(
                merchant="compumarts",
                url=url,
                status_code=429,
                retry_after_seconds=65,
                throttled_responses=2,
            )

    monkeypatch.setitem(
        build_curated_sku_csv.SCRAPERS, "compumarts", ThrottledScraper
    )
    samples, pages = await collect_samples(["compumarts"])

    assert samples == []
    assert pages == 0
    assert attempted == [urls[0]]
