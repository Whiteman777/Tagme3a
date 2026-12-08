import pytest
from sqlalchemy import select

from app.models.catalog import Product, ProductCategory
from scripts.import_product_spec_research import (
    ProductSpecResearchImportError,
    _source_matches_model,
    import_research_rows,
    parse_research_csv,
)

ASUS_B760M_K_D4_URL = (
    "https://www.asus.com/motherboards-components/motherboards/prime/prime-b760m-k-d4/techspec/"
)
ARCTIC_LIQUID_FREEZER_III_280_URL = (
    "https://www.arctic.de/media/5f/f8/f1/1708429821/Spec_Sheet_Liquid_Freezer_III_280_Black_EN.pdf"
)


def test_parse_manual_spec_research_rows() -> None:
    rows = parse_research_csv(
        "product_id,research_status,source_url,researched_specs_json\n"
        f"12,verified,{ASUS_B760M_K_D4_URL},"
        '"{""form_factor"":""MATX"",""max_memory_gb"":64}"\n'
        "13,unavailable,,{}\n"
    )

    assert rows[0].product_id == 12
    assert rows[0].status == "verified"
    assert rows[0].specs == {"form_factor": "MATX", "max_memory_gb": 64}
    assert rows[1].status == "unavailable"
    assert rows[1].source_url is None


def test_source_matches_model_identity_before_long_product_description() -> None:
    model = (
        "TUF GAMING X870E-PLUS WIFI 7 Motherboard – AMD AM5 Socket, Ryzen "
        "9000/8000/7000 Support, DDR5 Memory, PCIe 5.0, USB 4.0, WiFi 7"
    )
    source_url = (
        "https://www.asus.com/motherboards-components/motherboards/tuf-gaming/"
        "tuf-gaming-x870e-plus-wifi7/techspec/"
    )

    assert _source_matches_model(source_url, model)


def test_source_matches_intel_model_code_after_family_number() -> None:
    model = "Core i5-14600KF"
    source_url = (
        "https://www.intel.com/content/www/us/en/products/sku/236778/"
        "intel-core-i5-processor-14600kf-24m-cache/specifications.html"
    )

    assert _source_matches_model(source_url, model)


def test_source_matches_asus_wattage_name_to_official_power_supply_model() -> None:
    source_url = (
        "https://www.asus.com/motherboards-components/power-supply-units/"
        "tuf-gaming/tuf-gaming-1000g-white/techspec/"
    )

    assert _source_matches_model(source_url, "ASUS TUF Gaming 1000W Gold White Edition")
    assert not _source_matches_model(source_url, "ASUS ROG Strix 1000W Gold")


def test_source_matches_sku_in_official_product_variant_query() -> None:
    model = "Kingston FURY Beast RGB 32GB DDR5 KF560C36BBE2A-32"
    source_url = (
        "https://www.kingston.com/en/memory/gaming/kingston-fury-beast-ddr5-memory"
        "?partnum=KF560C36BBE2A-32"
    )

    assert _source_matches_model(source_url, model)


def test_source_matches_sku_in_parentheses_after_model_description() -> None:
    model = (
        "Corsair VENGEANCE LPX DDR4 RAM 32GB (2x16GB) 3200MHz CL16 "
        "Computer Memory - Black (CMK32GX4M2E3200C16)"
    )
    source_url = "https://www.corsair.com/us/en/p/memory/cmk32gx4m2e3200c16/vengeance-lpx-memory"

    assert _source_matches_model(source_url, model)


def test_source_matches_arctic_cooler_model_in_official_spec_sheet() -> None:
    assert _source_matches_model(ARCTIC_LIQUID_FREEZER_III_280_URL, "Liquid Freezer III 280 Black")


def test_source_matches_short_numeric_model_suffix_in_official_spec_sheet() -> None:
    source_url = "https://www.arctic.de/media/6b/50/57/1709195123/Spec_Sheet_Freezer_36_EN.pdf"

    assert _source_matches_model(source_url, "Freezer 36 CPU Cooler")


def test_source_matches_short_alphanumeric_case_model_code() -> None:
    source_url = "https://www.antec.com/product/case/c7-argb-white"

    assert _source_matches_model(source_url, "C7 ARGB White Mid-Tower Case")
    assert not _source_matches_model(
        "https://www.antec.com/product/case/c8-argb-white",
        "C7 ARGB White Mid-Tower Case",
    )


def test_source_matches_manufacturer_code_with_versioned_url() -> None:
    gsk_750_url = "https://www.antec.com/product/power/gsk-v2-750.php"
    csk_1000_url = "https://www.antec.com/product/power/csk-pro-atx-3-1-1000.php"
    skeleton_360_url = "https://www.antec.com/product/cooling/skeleton360-argb.php"

    assert _source_matches_model(gsk_750_url, "GSK750 ATX3.1 Power Supply")
    assert not _source_matches_model(gsk_750_url, "GSK850 ATX3.1 Power Supply")
    assert _source_matches_model(csk_1000_url, "CSK Pro 1000W Power Supply")
    assert _source_matches_model(
        skeleton_360_url,
        "Skeleton 360mm ARGB Liquid Cooler – BLACK Edition",
    )
    assert not _source_matches_model(
        "https://www.antec.com/product/cooling/skeleton360-argb-white.php",
        "Skeleton 360mm ARGB Liquid Cooler – BLACK Edition",
    )
    assert _source_matches_model(
        "https://www.arctic.de/en/Liquid-Freezer-III-Pro-360/ACFRE00180A",
        "Liquid Freezer III Pro 360 Black AIO Liquid CPU Cooler",
    )
    assert not _source_matches_model(
        "https://www.antec.com/product/power/gsk-v2-850.php",
        "GSK850 V2 White Power Supply",
    )
    assert _source_matches_model(
        "https://www.antec.com/product/power/gsk-v2-850-white.php",
        "GSK850 V2 White Power Supply",
    )


@pytest.mark.parametrize(
    "csv_text",
    [
        "product_id,research_status,source_url,researched_specs_json\n"
        '12,verified,,{"form_factor":"MATX"}\n',
        "product_id,research_status,source_url,researched_specs_json\n"
        f"12,verified,{ASUS_B760M_K_D4_URL},{{}}\n",
        "product_id,research_status,source_url,researched_specs_json\n12,pending,,{}\n",
        "product_id,research_status,source_url,researched_specs_json\n12,unavailable,,not-json\n",
    ],
)
def test_rejects_invalid_manual_spec_research_rows(csv_text: str) -> None:
    with pytest.raises(ProductSpecResearchImportError):
        parse_research_csv(csv_text)


@pytest.mark.asyncio
async def test_import_verified_specs_overrides_existing_values(
    session_factory, monkeypatch: pytest.MonkeyPatch
) -> None:
    import scripts.import_product_spec_research as importer

    async with session_factory() as session:
        session.add(
            Product(
                slug="prime-b760m-k-d4",
                category=ProductCategory.MOTHERBOARD,
                brand="ASUS",
                model="PRIME B760M-K D4",
                name="ASUS PRIME B760M-K D4",
                specs={"form_factor": "ATX", "memory": "DDR4"},
            )
        )
        await session.commit()

    monkeypatch.setattr(importer, "AsyncSessionLocal", session_factory)
    rows = parse_research_csv(
        "product_id,research_status,source_url,researched_specs_json\n"
        f"1,verified,{ASUS_B760M_K_D4_URL},"
        '"{""form_factor"":""MATX"",""max_memory_gb"":64}"\n'
    )
    counts = await import_research_rows(rows, dry_run=False)

    async with session_factory() as session:
        product = await session.scalar(select(Product).where(Product.id == 1))

    assert counts == {"verified": 1, "unavailable": 0, "ambiguous": 0}
    assert product is not None
    assert product.specs == {
        "form_factor": "MATX",
        "memory": "DDR4",
        "max_memory_gb": 64,
    }
    assert product.manual_spec_research_status == "verified"
    assert product.manual_spec_source_url == ASUS_B760M_K_D4_URL
    assert product.manual_spec_researched_at is not None


@pytest.mark.asyncio
async def test_import_rejects_wrong_domain_or_wrong_model(
    session_factory, monkeypatch: pytest.MonkeyPatch
) -> None:
    import scripts.import_product_spec_research as importer

    async with session_factory() as session:
        session.add(
            Product(
                slug="prime-b760m-k-d4",
                category=ProductCategory.MOTHERBOARD,
                brand="ASUS",
                model="PRIME B760M-K D4",
                name="ASUS PRIME B760M-K D4",
                specs={},
            )
        )
        await session.commit()

    monkeypatch.setattr(importer, "AsyncSessionLocal", session_factory)
    for source_url in (
        "https://merchant.example/products/prime-b760m-k-d4",
        "https://www.asus.com/motherboards-components/motherboards/prime/"
        "prime-b760m-a-wifi-d4/techspec/",
    ):
        rows = parse_research_csv(
            "product_id,research_status,source_url,researched_specs_json\n"
            f'1,verified,{source_url},{{"form_factor":"MATX"}}\n'
        )
        with pytest.raises(ProductSpecResearchImportError):
            await import_research_rows(rows, dry_run=True)
