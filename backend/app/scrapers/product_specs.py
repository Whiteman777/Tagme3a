"""Conservative extraction of compatibility specifications from product pages."""

import json
import re
from collections.abc import Iterator
from typing import Any
from urllib.parse import unquote, urljoin, urlparse

from selectolax.lexbor import LexborHTMLParser

from app.models.catalog import ProductCategory

_OFFICIAL_DOMAINS = {
    "acer": ("acer.com",),
    "addlink": ("addlink.com",),
    "antec": ("antec.com",),
    "arctic": ("arctic.de",),
    "amd": ("amd.com",),
    "asrock": ("asrock.com",),
    "asus": ("asus.com",),
    "coolermaster": ("coolermaster.com",),
    "corsair": ("corsair.com",),
    "crucial": ("crucial.com",),
    "deepcool": ("deepcool.com",),
    "dell": ("dell.com",),
    "gskill": ("gskill.com",),
    "gigabyte": ("gigabyte.com",),
    "hp": ("hp.com",),
    "intel": ("intel.com",),
    "kingston": ("kingston.com",),
    "lenovo": ("lenovo.com",),
    "msi": ("msi.com",),
    "nvidia": ("nvidia.com",),
    "noctua": ("noctua.at",),
    "nzxt": ("nzxt.com",),
    "palit": ("palit.com",),
    "pny": ("pny.com",),
    "samsung": ("samsung.com",),
    "seagate": ("seagate.com",),
    "sapphire": ("sapphiretech.com",),
    "teamgroup": ("teamgroupinc.com",),
    "thermalright": ("thermalright.com",),
    "westerndigital": ("westerndigital.com",),
    "xfx": ("xfxforce.com",),
    "zotac": ("zotac.com",),
}

_GENERIC_MODEL_TOKENS = {
    "amd",
    "card",
    "cpu",
    "desktop",
    "edition",
    "geforce",
    "gaming",
    "graphics",
    "gpu",
    "intel",
    "laptop",
    "motherboard",
    "nvidia",
    "oc",
    "pcie",
    "processor",
    "professional",
    "radeon",
    "rtx",
    "series",
}


def extract_product_specs(html: str, category: ProductCategory) -> dict[str, str]:
    """Extract recognized key/value specifications from JSON-LD and HTML tables."""
    document = LexborHTMLParser(html)
    pairs: list[tuple[str, Any]] = []

    for script in document.css('script[type="application/ld+json"]'):
        try:
            data = json.loads(script.text(strip=True))
        except (json.JSONDecodeError, TypeError):
            continue
        pairs.extend(_jsonld_properties(data))

    for row in document.css("table tr"):
        cells = row.css("th, td")
        if len(cells) < 2:
            continue
        label = cells[0].text(strip=True)
        value = " ".join(cell.text(strip=True) for cell in cells[1:])
        if label and value:
            pairs.append((label, value))

    for definition_list in document.css("dl"):
        label = ""
        for item in definition_list.css("dt, dd"):
            if item.tag == "dt":
                label = item.text(strip=True)
            elif label:
                pairs.append((label, item.text(strip=True)))
                label = ""

    specs: dict[str, str] = {}
    for label, raw_value in pairs:
        key = _canonical_key(label, category)
        value = _text_value(raw_value)
        if key is not None and value:
            specs.setdefault(key, value)
    return specs


def extract_official_spec_url(
    html: str,
    *,
    brand: str,
    model: str,
    page_url: str,
) -> str | None:
    domains = _OFFICIAL_DOMAINS.get(re.sub(r"[^a-z0-9]", "", brand.casefold()))
    if not domains:
        return None

    model_tokens = re.findall(r"[a-z0-9]+", model.casefold())
    model_codes = [
        token
        for token in model_tokens
        if len(token) >= 3
        and sum(char.isdigit() for char in token) >= 2
        and not token.endswith(("gb", "tb", "ghz", "mhz", "hz", "mm", "w", "gddr", "ddr"))
    ]
    brand_tokens = set(re.findall(r"[a-z0-9]+", brand.casefold()))
    distinguishing_tokens = {
        token
        for token in model_tokens
        if len(token) >= 3
        and not any(char.isdigit() for char in token)
        and token not in _GENERIC_MODEL_TOKENS
        and token not in brand_tokens
    }
    if not model_codes:
        return None

    document = LexborHTMLParser(html)
    candidates: list[tuple[int, str]] = []
    for anchor in document.css("a[href]"):
        url = urljoin(page_url, anchor.attributes.get("href", "").strip())
        if not is_official_manufacturer_url(url, brand):
            continue
        parsed = urlparse(url)
        if parsed.path.casefold().endswith((".pdf", ".zip")):
            continue
        link_text = " ".join((anchor.text(strip=True), unquote(parsed.path))).casefold()
        compact_link = re.sub(r"[^a-z0-9]", "", link_text)
        if not any(token in compact_link for token in model_codes):
            continue
        if not all(token in compact_link for token in distinguishing_tokens):
            continue
        priority = 0 if any(word in link_text for word in ("spec", "product", "technical")) else 1
        candidates.append((priority, url))
    return min(candidates)[1] if candidates else None


def is_official_manufacturer_url(url: str, brand: str) -> bool:
    domains = _OFFICIAL_DOMAINS.get(re.sub(r"[^a-z0-9]", "", brand.casefold()))
    if not domains:
        return False
    parsed = urlparse(url)
    try:
        port = parsed.port
    except ValueError:
        return False
    host = (parsed.hostname or "").casefold().removeprefix("www.")
    path_parts = {part for part in unquote(parsed.path).casefold().split("/") if part}
    if (
        parsed.scheme != "https"
        or parsed.username is not None
        or parsed.password is not None
        or port not in (None, 443)
        or not parsed.path.strip("/")
        or path_parts.intersection(
            {"account", "admin", "ajax", "api", "cart", "checkout", "login", "search"}
        )
    ):
        return False
    return any(host == domain or host.endswith(f".{domain}") for domain in domains)


def _jsonld_properties(value: Any) -> Iterator[tuple[str, Any]]:
    if isinstance(value, list):
        for item in value:
            yield from _jsonld_properties(item)
        return
    if not isinstance(value, dict):
        return

    properties = value.get("additionalProperty", ())
    if isinstance(properties, dict):
        properties = [properties]
    if isinstance(properties, list):
        for prop in properties:
            if not isinstance(prop, dict):
                continue
            label = prop.get("name") or prop.get("propertyID")
            spec_value = prop.get("value")
            if label and spec_value is not None:
                yield str(label), spec_value

    for key, child in value.items():
        if key not in {"additionalProperty", "@context"}:
            yield from _jsonld_properties(child)


def _text_value(value: Any) -> str:
    if isinstance(value, (list, tuple, set)):
        return ", ".join(str(item).strip() for item in value if str(item).strip())
    return str(value).strip()


def _canonical_key(label: str, category: ProductCategory) -> str | None:
    normalized = re.sub(r"[^a-z0-9]+", " ", label.casefold()).strip()
    if not normalized:
        return None

    if "socket" in normalized:
        return "sockets" if category == ProductCategory.COOLER else "socket"
    if "memory" in normalized or "ram type" in normalized or normalized == "ddr":
        if category == ProductCategory.RAM:
            return "type"
        return "memory"
    if "form factor" in normalized or "motherboard support" in normalized:
        if category == ProductCategory.CASE and (
            "support" in normalized or "motherboard" in normalized
        ):
            return "supported_form_factors"
        return "form_factor"
    if category == ProductCategory.CPU and normalized in {
        "tdp",
        "thermal design power",
        "processor power",
    }:
        return "tdp"
    if category == ProductCategory.GPU:
        if "connector" in normalized and ("power" in normalized or "pcie" in normalized):
            return "power_connectors"
        if (
            "minimum psu" in normalized
            or "recommended psu" in normalized
            or "minimum power supply" in normalized
            or "recommended power supply" in normalized
        ):
            return "minimum_psu_w"
        if normalized in {
            "tdp",
            "thermal design power",
            "power consumption",
            "tgp",
            "tbp",
            "total graphics power",
            "total board power",
        }:
            return "tdp"
        if "length" in normalized and ("card" in normalized or "gpu" in normalized):
            return "length_mm"
    if category == ProductCategory.MOTHERBOARD:
        if normalized in {"m2 slots", "m 2 slots", "m2 slot count"}:
            return "m2_slots"
        if "sata" in normalized and "port" in normalized:
            return "sata_ports"
    if (
        category == ProductCategory.CASE
        and ("gpu" in normalized or "graphics card" in normalized or "vga" in normalized)
        and ("length" in normalized or "clearance" in normalized)
    ):
        return "max_gpu_mm"
    if (
        category == ProductCategory.CASE
        and "cooler" in normalized
        and ("height" in normalized or "clearance" in normalized)
    ):
        return "max_cooler_mm"
    if category == ProductCategory.COOLER:
        if "height" in normalized:
            return "height_mm"
        if "tdp" in normalized or "cooling capacity" in normalized:
            return "tdp_rating"
    if category == ProductCategory.PSU:
        if "connector" in normalized and ("pcie" in normalized or "gpu" in normalized):
            return "pcie_connectors"
        if "watt" in normalized or normalized in {"power output", "rated power"}:
            return "wattage"
    if category == ProductCategory.STORAGE and normalized in {
        "interface",
        "storage interface",
        "bus interface",
    }:
        return "interface"
    return None
