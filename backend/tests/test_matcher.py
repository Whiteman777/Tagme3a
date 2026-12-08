"""M3 matcher tests: normalization, hard gates, fuzzy aliases and suggestions."""

from decimal import Decimal

import pytest
from sqlalchemy import select

from app.core.config import settings
from app.core.db import AsyncSession
from app.models.catalog import Product, ProductAlias, ProductCategory
from app.models.scraping import MatchStatus
from app.services.matcher import (
    canonical_text,
    embedding,
    infer_category,
    learn_alias,
    match_listing,
    model_codes,
    vector_literal,
)


def test_normalization_splits_codes_and_drops_marketing_noise() -> None:
    assert canonical_text("Gigabyte GeForce RTX4060 WINDFORCE OC Graphics Card") == (
        "gigabyte rtx 4060 windforce"
    )
    assert model_codes("AMD Ryzen 5 7600X3D Processor") == frozenset({"7600x3d"})
    assert model_codes("Core i5-14600KF") == frozenset({"14600kf"})
    assert canonical_text("Intel® Core™ i5 processor 14600KF") == "intel core i5 14600kf"


def test_embedding_is_deterministic_and_normalized() -> None:
    first = embedding("AMD Ryzen 5 7600", dimensions=32)
    second = embedding("amd ryzen 5 7600", dimensions=32)

    assert first == second
    assert len(first) == 32
    assert abs(sum(value * value for value in first) - 1.0) < 0.001
    assert vector_literal(first).startswith("[")


@pytest.mark.parametrize(
    ("title", "expected"),
    [
        ("AMD Ryzen 5 3400G with Radeon RX Vega 11 Graphics", "cpu"),
        ("AMD Ryzen 5 7600 AM5 Processor with Wraith Cooler", "cpu"),
        ("2B Gaming Laptop Fan 5 Fans with Led Metal Fan", None),
        (
            "ASUS TUF Gaming A15 Laptop Ryzen 7 7445HS RTX 3050 8GB",
            "laptop",
        ),
        (
            "Acer Aspire 5 A515-45G-R23H AMD Ryzen 7-5700U Radeon RX640 Laptop",
            "laptop",
        ),
        (
            "ACER A315-23-R43B AMD Ryzen 5 3500U Radeon Vega 8 4GB RAM 1TB HDD WIN10",
            "laptop",
        ),
        (
            "HP 15-fd1062ne Ultra 7 155H Intel Arc 8GB DDR5 512GB NVMe",
            "laptop",
        ),
        (
            "Dell Pro 14 Intel Core 5 120U 8GB LPDDR5x 512GB NVMe",
            "laptop",
        ),
        (
            "ASUS Zenbook A14 Snapdragon X2 Elite 16GB LPDDR5x",
            "laptop",
        ),
        (
            "ASUS ROG Zephyrus G16 Ultra 9 RTX 4070",
            "laptop",
        ),
        (
            "Samsung 9100 Pro 1TB PCIe 5.0 NVMe SSD with LPDDR cache",
            "storage",
        ),
        ("NVIDIA GeForce RTX 4070 Graphics Card", "gpu"),
        ("Asus TUF T500 Mini Gaming Desktop Core i5 RTX 3050", "prebuilt"),
        ("Dell OptiPlex 3080 Core i5 10500 8GB RAM 256GB SSD", "prebuilt"),
        ("Apple MacBook Neo A18 Pro 6-core CPU 256GB SSD", "laptop"),
        ("PSU Cooler Master X Silent Edge Platinum 1100W", "psu"),
        ("Aerocool Verkho 4 CPU Air Cooler 145W TDP", "cooler"),
        ("Cooler Master MWE Gold 1250 V2 Full Modular 1250W 80+ Gold", "psu"),
        ("Cooler Master MWE Bronze V3 750 W", "psu"),
        ("Cooler Master Cosmos C700M E-ATX Full Tower Case", "case"),
        ("Cooler Master Cosmos C700M with PCIe Riser and Tempered Glass", "case"),
        ("Cooler Master MasterBox MB511 + MWE 650 Bronze", None),
        ("MasterLiquid 360 ATMOS TD500 MAX Edition", None),
        (
            "Xigmatek Crystal Storm Mid Tower Case with Valkyrie 750W Power Supply Combo",
            "case",
        ),
        (
            "Fractal Design Mood PC Case, conceals 325mm graphics card, motherboard compatible, "
            "easy access build",
            "case",
        ),
        ("Processor AMD Ryzen 3 3100 with Wraith Stealth Cooler", "cpu"),
        ("Samsung DDR5 Laptop RAM SODIMM 16GB", "ram"),
        ("MSI Katana 15 HX Intel Core i7 RTX 5050 16GB DDR5", "laptop"),
        ("ASUS TUF A16 Ryzen 9 RTX 5060 16GB DDR5", "laptop"),
        ("ASUS F16 Intel Core i7 RTX 5060 16GB DDR5", "laptop"),
        ("Gigabyte A16 Intel Core i7 RTX 5060 16GB DDR5", "laptop"),
        ("Arctic MX-6 Thermal Paste for CPU and Graphics Cards", "cooler"),
        (
            "Corsair iCUE LINK TITAN 240 RX RGB White AIO Liquid CPU Cooler with Dual RX120 "
            "RGB Fans",
            "cooler",
        ),
        (
            "Gigabyte RTX 5070 Ti features 16GB GDDR7 and requires a 750W PSU",
            "gpu",
        ),
        (
            "XFX Radeon RX 7900 XT with 5376 stream processors and 20GB GDDR6",
            "gpu",
        ),
        (
            "XFX SPEEDSTER SWFT 210 RX 6650 XT 8GB GDDR6, 500W PSU Required",
            "gpu",
        ),
        (
            "ASUS PRIME A620M-K motherboard with PCIe 4.0 graphics card support",
            "motherboard",
        ),
        (
            "APNX AP1-V White Tower ARGB CPU Air Cooler, Intel and AMD Ryzen compatible",
            "cooler",
        ),
        (
            "ASUS Pro WS WRX80 workstation motherboard for Threadripper PRO",
            "motherboard",
        ),
        ("Marvo Headset & Mouse Gaming Combo MH01BK", "peripheral"),
        ("Dell OptiPlex 3090 Tower Core i5 8GB DDR4 1TB HDD Wired Keyboard Mouse", "prebuilt"),
        ("Dell Pro Max Tower Workstation Core Ultra 7 32GB DDR5 1TB SSD", "prebuilt"),
        ("GIGABYTE B650E AORUS STEALTH ICE Motherboard", "motherboard"),
        ("GIGABYTE B660 GAMING X DDR4", "motherboard"),
        ("Lenovo LOQ 15IRX9 i7 13650HX RTX 3050 8GB", "laptop"),
        ("PC Build AMD Ryzen 5 3400G ASUS B450M-K 8GB DDR4", None),
        ("Glorious Keyboard GMMK PRebuilt Mechanical Gaming RGB Brown Switch", "peripheral"),
        ("Maono USB/XLR Dynamic Microphone Gaming Desktop Stand", "peripheral"),
        ("Bundle AMD Ryzen 5 5600 ASUS B550 Motherboard GeForce RTX 5050", None),
    ],
)
def test_category_inference_avoids_common_listing_misclassification(
    title: str, expected: str | None
) -> None:
    category = infer_category(title)
    assert (category.value if category is not None else None) == expected


async def test_fuzzy_variant_auto_matches_seeded_product(
    db: AsyncSession, seeded: None
) -> None:
    result = await match_listing(db, "Gigabyte GeForce RTX 4060 WINDFORCE OC 8G Graphics Card")

    assert result.status == MatchStatus.AUTO_MATCHED
    assert result.product is not None
    assert result.product.slug == "rtx-4060-windforce"
    assert result.confidence is not None and result.confidence >= settings.MATCH_AUTO_MIN


async def test_conflicting_model_codes_are_not_auto_matched(
    db: AsyncSession, seeded: None
) -> None:
    result = await match_listing(db, "AMD Ryzen 5 7600X3D Raphael AM5 Boxed Processor")

    assert result.status == MatchStatus.UNMATCHED
    assert result.product is None


@pytest.mark.parametrize(
    ("catalog_model", "listing_title"),
    [
        (
            "RTX 5080 AORUS MASTER 16G",
            "GIGABYTE GeForce RTX 4070 Ti SUPER WINDFORCE OC 16G Graphics Card",
        ),
        (
            "RTX 5070 12GB",
            "ASUS GeForce RTX 5070 Ti 12GB Graphics Card",
        ),
    ],
)
async def test_gpu_generation_and_suffix_conflicts_are_hard_gates(
    db: AsyncSession, catalog_model: str, listing_title: str
) -> None:
    product = Product(
        slug=f"gpu-{catalog_model.lower().replace(' ', '-')}",
        category=ProductCategory.GPU,
        brand="Gigabyte" if "AORUS" in catalog_model else "ASUS",
        model=catalog_model,
        name=f"GeForce {catalog_model} Graphics Card",
        specs={"vram": "16GB" if "16G" in catalog_model else "12GB"},
    )
    db.add(product)
    await db.flush()

    result = await match_listing(db, listing_title)

    assert result.status == MatchStatus.UNMATCHED
    assert result.product is None
    assert result.suggestion is None
    assert result.suggestion is None


async def test_laptop_cpu_gpu_and_ram_variant_conflicts_are_not_matched(
    db: AsyncSession, seeded: None
) -> None:
    result = await match_listing(
        db,
        "ASUS TUF Gaming A15 FA506NCG Ryzen 7 7445HS 8GB 512GB SSD "
        "NVIDIA GeForce RTX 3050 4GB 15.6 FHD 144Hz",
        brand="ASUS",
    )

    assert result.status == MatchStatus.UNMATCHED
    assert result.product is None
    assert result.suggestion is None


async def test_laptop_ram_capacity_conflict_is_not_matched(
    db: AsyncSession, seeded: None
) -> None:
    result = await match_listing(
        db,
        "ASUS TUF Gaming A15 Ryzen 7 7435HS 8GB - 512GB SSD "
        "RTX 4050 6GB 15.6 FHD 144Hz",
        brand="ASUS",
    )

    assert result.status == MatchStatus.UNMATCHED
    assert result.product is None
    assert result.suggestion is None


@pytest.mark.parametrize(
    ("title", "brand", "wrong_slug"),
    [
        (
            "Gigabyte NVIDIA GeForce RTX 4060 Ti WINDFORCE OC Graphics Card",
            "Gigabyte",
            "rtx-4060-windforce",
        ),
        ("MSI GeForce RTX 4070 TI SUPER 16G GAMING X SLIM", "MSI", "rtx-4070-super"),
        ("NZXT H7 Flow ATX Mid Tower Case", "NZXT", "case-nzxt-h5"),
        ("Seasonic Prime TX-750 750W 80 Titanium Full Modular", "Seasonic", "psu-750w-gold"),
        ("DeepCool DQ750-M V2L 80+Gold", "DEEPCOOL", "psu-750w-gold"),
        (
            "RAM CORSAIR VENGEANCE DDR5 64GB 6000 CL40 Desktop Memory",
            "CORSAIR",
            "ddr5-16g-6000",
        ),
        ("HIKSEMI FUTURE 1TB PCIe 4.0 NVMe M.2 SSD", "HIKSEMI", "ssd-1tb-nvme"),
        ("MSI MAG Z790 TOMAHAWK WIFI DDR5 Motherboard", "MSI", "z790-a"),
    ],
)
async def test_similar_titles_are_not_false_positives(
    db: AsyncSession,
    seeded: None,
    title: str,
    brand: str,
    wrong_slug: str,
) -> None:
    result = await match_listing(db, title, brand=brand)

    assert result.status == MatchStatus.UNMATCHED
    assert result.product is None
    assert result.suggestion is None or result.suggestion.slug != wrong_slug


@pytest.mark.parametrize(
    ("title", "wrong_slug"),
    [
        (
            "G.Skill Trident Z5 RGB Series 64GB (2 x 32GB) DDR5 6000 MHz Memory Kit",
            "ddr5-32g-6000",
        ),
        (
            "G.Skill Trident Z5 Royal Neo RGB 32GB Kit (2x16GB) DDR5 8000MT/s CL38",
            "ddr5-32g-6000",
        ),
        (
            "Sapphire Pure AMD Radeon RX 7800 XT Gaming Graphics Card 16GB GDDR6",
            "rx-7800-xt",
        ),
        ("GIGABYTE GeForce RTX 4060 GAMING OC 8G GRAPHIC CARD", "rtx-4060-windforce"),
        ("MSI Gaming RTX 4070 Super 12G Gaming X Slim Graphics Card", "rtx-4070-super"),
    ],
)
async def test_capacity_speed_and_variant_conflicts_are_not_auto_matched(
    db: AsyncSession, seeded: None, title: str, wrong_slug: str
) -> None:
    result = await match_listing(db, title)

    assert result.status == MatchStatus.UNMATCHED
    assert result.product is None
    assert result.suggestion is None or result.suggestion.slug != wrong_slug


async def test_trademark_marks_do_not_break_auto_matching(
    db: AsyncSession, seeded: None
) -> None:
    result = await match_listing(db, "Intel® Core™ i5 processor 14600KF", brand="Intel")

    assert result.status == MatchStatus.AUTO_MATCHED
    assert result.product is not None and result.product.slug == "intel-i5-14600kf"


async def test_exact_capacity_kit_auto_matches(db: AsyncSession, seeded: None) -> None:
    result = await match_listing(
        db, "G.SKILL Trident Z5 Neo RGB DDR5 32GB (2x16GB) 6000MT/s CL30"
    )

    assert result.status == MatchStatus.AUTO_MATCHED
    assert result.product is not None and result.product.slug == "ddr5-32g-6000"


async def test_bundle_listing_is_never_auto_matched(db: AsyncSession, seeded: None) -> None:
    results = [
        await match_listing(
            db,
            "R7-7800X3D/4070TI SUPER -BUILD- ASUS PRIME X670P WIFI - RYZEN 7 7800X3D Tray",
        ),
        await match_listing(
            db,
            "PANDA R7 8700G GIGABYTE B650M H Ryzen 7 8700G Lexar 16GB DDR5 "
            "NM620 256GB Xigmatek Case 600W PSU",
        ),
        await match_listing(
            db,
            "Bundle AMD Ryzen 5 5600 ASUS B550 Motherboard GeForce RTX 5050",
        ),
        await match_listing(
            db,
            "XFX Builds AMD Ryzen 5 8400F MSI A620M-E Lexar 16GB RX 7600 XT "
            "Patriot P300 512GB XFX 750W Power Supply",
        ),
        await match_listing(db, "Antec VX310 Mid Tower Case & PSU Combo"),
    ]

    for result in results:
        assert result.status == MatchStatus.UNMATCHED
        assert result.product is None
        assert result.reason == "bundle_or_combo"


async def test_low_confidence_returns_a_suggestion(
    db: AsyncSession, seeded: None, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(settings, "MATCH_AUTO_MIN", Decimal("1.01"))
    monkeypatch.setattr(settings, "MATCH_REVIEW_MIN", Decimal("0.80"))

    result = await match_listing(db, "Gigabyte RTX 4060 WINDFORCE OC")

    assert result.status == MatchStatus.UNMATCHED
    assert result.product is None
    assert result.suggestion is not None
    assert result.suggestion.slug == "rtx-4060-windforce"
    assert result.suggestion_confidence is not None


async def test_learned_alias_is_reused(db: AsyncSession, seeded: None) -> None:
    product = await db.scalar(select(Product).where(Product.slug == "ryzen-5-7600"))
    assert product is not None

    assert await learn_alias(db, product, "R5 7600 Tray Bundle", reviewed_by=1)
    await db.flush()

    aliases = (await db.scalars(select(ProductAlias))).all()
    assert len(aliases) == 1
    assert aliases[0].source == "manual"

    result = await match_listing(db, "R5 7600 Tray Bundle")
    assert result.status == MatchStatus.AUTO_MATCHED
    assert result.product is not None and result.product.id == product.id
