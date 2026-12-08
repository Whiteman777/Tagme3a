"""Helpers for deciding when catalog products need one-time spec enrichment."""

from datetime import UTC, datetime, timedelta
from urllib.parse import unquote, urlparse

from app.models.catalog import Product, ProductCategory

_RETRY_AFTER = timedelta(days=7)

_REQUIRED_SPEC_GROUPS = {
    ProductCategory.CPU: (("socket", "cpu_socket"), ("tdp", "power_draw_w", "wattage")),
    ProductCategory.GPU: (
        ("tdp", "power_draw_w", "wattage"),
        ("length_mm", "length", "card_length_mm"),
    ),
    ProductCategory.MOTHERBOARD: (
        ("socket", "cpu_socket", "socket_type"),
        ("memory", "memory_type", "ram_type"),
        ("form_factor", "board_form_factor"),
    ),
    ProductCategory.RAM: (("type", "memory_type", "ddr", "ram_type"),),
    ProductCategory.PSU: (("wattage", "power_w", "watts"),),
    ProductCategory.CASE: (
        ("supported_form_factors", "form_factors", "motherboard_form_factors", "form_factor"),
    ),
    ProductCategory.COOLER: (
        ("sockets", "socket", "cpu_sockets"),
        ("height_mm", "height", "cooler_height_mm"),
        ("tdp_rating", "tdp", "max_tdp"),
    ),
    ProductCategory.STORAGE: (("interface", "bus", "connection", "storage_interface"),),
}

_FORBIDDEN_PATH_PARTS = {
    "account",
    "admin",
    "ajax",
    "api",
    "cart",
    "checkout",
    "compare",
    "login",
    "register",
    "search",
    "wishlist",
}


def needs_spec_enrichment(product: Product, *, now: datetime | None = None) -> bool:
    if product.category not in _REQUIRED_SPEC_GROUPS:
        return False
    if not _missing_spec_groups(product.specs or {}, product.category):
        return False
    if product.specs_enrichment_status in {"checked", "blocked"}:
        return False
    if product.specs_enrichment_status == "failed":
        attempted_at = product.specs_enrichment_attempted_at
        if attempted_at is not None:
            now = now or datetime.now(UTC)
            if attempted_at.tzinfo is None:
                attempted_at = attempted_at.replace(tzinfo=UTC)
            if (now - attempted_at).total_seconds() < _RETRY_AFTER.total_seconds():
                return False
    return True


def needs_manufacturer_specs(product: Product, *, now: datetime | None = None) -> bool:
    if product.category not in _REQUIRED_SPEC_GROUPS:
        return False
    if not _missing_spec_groups(product.specs or {}, product.category):
        return False
    if product.manufacturer_specs_status in {"checked", "unavailable", "blocked"}:
        return False
    if product.manufacturer_specs_status == "failed":
        attempted_at = product.manufacturer_specs_attempted_at
        if attempted_at is not None:
            now = now or datetime.now(UTC)
            if attempted_at.tzinfo is None:
                attempted_at = attempted_at.replace(tzinfo=UTC)
            if (now - attempted_at).total_seconds() < _RETRY_AFTER.total_seconds():
                return False
    return True


def is_public_product_url(url: str, merchant_base_url: str) -> bool:
    candidate = urlparse(url)
    merchant = urlparse(merchant_base_url)
    try:
        candidate_port = candidate.port
    except ValueError:
        return False
    candidate_host = (candidate.hostname or "").casefold().removeprefix("www.")
    merchant_host = (merchant.hostname or "").casefold().removeprefix("www.")
    if (
        candidate.scheme != "https"
        or not candidate_host
        or not merchant_host
        or candidate.username is not None
        or candidate.password is not None
        or candidate_port not in (None, 443)
        or not (candidate_host == merchant_host or candidate_host.endswith(f".{merchant_host}"))
    ):
        return False
    path_parts = {part for part in unquote(candidate.path).casefold().split("/") if part}
    return bool(path_parts) and not path_parts.intersection(_FORBIDDEN_PATH_PARTS)


def merge_missing_specs(existing: dict[str, object], enriched: dict[str, str]) -> dict[str, object]:
    merged = dict(existing)
    present = {key.casefold() for key, value in merged.items() if _has_value(value)}
    for key, value in enriched.items():
        if key.casefold() not in present:
            merged[key] = value
            present.add(key.casefold())
    return merged


def _missing_spec_groups(specs: dict[str, object], category: ProductCategory) -> bool:
    present = {key.casefold() for key, value in specs.items() if _has_value(value)}
    return any(
        not any(name in present for name in aliases) for aliases in _REQUIRED_SPEC_GROUPS[category]
    )


def _has_value(value: object) -> bool:
    return value not in (None, "", [], {})
