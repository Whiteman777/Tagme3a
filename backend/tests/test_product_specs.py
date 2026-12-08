from app.models.catalog import ProductCategory
from app.scrapers.product_specs import (
    extract_official_spec_url,
    extract_product_specs,
    is_official_manufacturer_url,
)
from app.services.spec_enrichment import is_public_product_url, merge_missing_specs


def test_extracts_specs_from_product_tables_and_json_ld() -> None:
    html = """
    <script type="application/ld+json">
      {"@type":"Product","additionalProperty":[
        {"@type":"PropertyValue","name":"Socket","value":"AM5"},
        {"@type":"PropertyValue","name":"TDP","value":"65 W"}
      ]}
    </script>
    <table>
      <tr><th>Socket</th><td>AM4</td></tr>
      <tr><th>Memory Type</th><td>DDR5</td></tr>
    </table>
    """

    specs = extract_product_specs(html, ProductCategory.CPU)

    assert specs == {"socket": "AM5", "tdp": "65 W", "memory": "DDR5"}


def test_extracts_case_and_cooler_fit_specs() -> None:
    case_specs = extract_product_specs(
        """
        <table>
          <tr><th>Supported Motherboard Form Factors</th><td>ATX, Micro-ATX</td></tr>
          <tr><th>Maximum GPU Length</th><td>380 mm</td></tr>
        </table>
        """,
        ProductCategory.CASE,
    )
    cooler_specs = extract_product_specs(
        """
        <script type="application/ld+json">
          {"additionalProperty":[
            {"name":"Supported Sockets","value":"AM5, AM4, LGA1700"},
            {"name":"Height","value":"155 mm"},
            {"name":"Cooling Capacity","value":"220 W"}
          ]}
        </script>
        """,
        ProductCategory.COOLER,
    )

    assert case_specs == {
        "supported_form_factors": "ATX, Micro-ATX",
        "max_gpu_mm": "380 mm",
    }
    assert cooler_specs == {
        "sockets": "AM5, AM4, LGA1700",
        "height_mm": "155 mm",
        "tdp_rating": "220 W",
    }


def test_extracts_specification_definition_lists() -> None:
    specs = extract_product_specs(
        "<dl><dt>Wattage</dt><dd>850 W</dd></dl>",
        ProductCategory.PSU,
    )

    assert specs == {"wattage": "850 W"}


def test_enrichment_only_accepts_same_merchant_public_product_urls() -> None:
    base_url = "https://www.sigma-computer.com"

    assert is_public_product_url("https://sigma-computer.com/products/cpu", base_url)
    assert not is_public_product_url("https://outside.example/products/cpu", base_url)
    assert not is_public_product_url("https://sigma-computer.com/cart", base_url)
    assert not is_public_product_url("https://sigma-computer.com/products/%63art", base_url)
    assert not is_public_product_url("https://sigma-computer.com:invalid/products/cpu", base_url)
    assert not is_public_product_url("http://sigma-computer.com/products/cpu", base_url)


def test_official_manufacturer_link_requires_allowlisted_domain_and_model() -> None:
    page_url = "https://sigma-computer.com/products/ryzen-5-7600"
    html = """
      <a href="https://www.amd.com/en/products/processors/ryzen-5-7600">
        AMD Ryzen 5 7600 specifications
      </a>
      <a href="https://attacker.example/amd-ryzen-5-7600">Ryzen 5 7600 specs</a>
      <a href="https://www.amd.com/en/products/ryzen-9-7950x">Other CPU</a>
    """

    url = extract_official_spec_url(
        html,
        brand="AMD",
        model="Ryzen 5 7600",
        page_url=page_url,
    )

    assert url == "https://www.amd.com/en/products/processors/ryzen-5-7600"
    assert url is not None
    assert is_official_manufacturer_url(url, "AMD")
    assert not is_official_manufacturer_url("https://www.amd.com/cart/ryzen-5-7600", "AMD")
    assert not is_official_manufacturer_url(
        "https://amd.com.attacker.example/products/ryzen-5-7600", "AMD"
    )
    assert is_official_manufacturer_url("https://nzxt.com/en-intl/products/h5-flow", "NZXT")
    assert not is_official_manufacturer_url("https://nzxt.com/cart/h5-flow", "NZXT")
    assert (
        extract_official_spec_url(
            '<a href="https://rog.asus.com/rog-astral-rtx5090">ROG Astral RTX 5090</a>',
            brand="ASUS",
            model="ProArt GeForce RTX 5090 OC Edition 32GB GDDR7",
            page_url=page_url,
        )
        is None
    )


def test_enrichment_fills_missing_specs_without_overwriting_curated_values() -> None:
    merged = merge_missing_specs(
        {"socket": "AM5", "custom": "kept"},
        {"socket": "AM4", "tdp": "65 W"},
    )

    assert merged == {"socket": "AM5", "custom": "kept", "tdp": "65 W"}
