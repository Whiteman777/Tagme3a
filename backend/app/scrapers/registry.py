"""Merchant adapter registry keyed by ``Merchant.adapter_key``."""

from app.scrapers.base import BaseScraper
from app.scrapers.compumarts import CompumartsScraper
from app.scrapers.nekhely import NekhelyScraper
from app.scrapers.sigma import SigmaScraper
from app.scrapers.twob import TwoBScraper

SCRAPERS: dict[str, type[BaseScraper]] = {
    scraper.key: scraper
    for scraper in (SigmaScraper, CompumartsScraper, NekhelyScraper, TwoBScraper)
}


RECOMMENDATION_CATEGORIES = (
    "cpu",
    "gpu",
    "motherboard",
    "ram",
    "psu",
    "case",
    "cooler",
    "storage",
    "laptop",
)


def category_coverage() -> dict[str, tuple[str, ...]]:
    """Return verified category coverage by merchant adapter."""
    coverage: dict[str, list[str]] = {category: [] for category in RECOMMENDATION_CATEGORIES}
    for merchant, scraper_type in SCRAPERS.items():
        seeds = scraper_type().category_seeds()
        for category in seeds:
            if category in coverage:
                coverage[category].append(merchant)
    return {category: tuple(merchants) for category, merchants in coverage.items()}


def get_scraper(key: str) -> type[BaseScraper]:
    try:
        return SCRAPERS[key.casefold()]
    except KeyError as exc:
        raise ValueError(f"No scraper adapter registered for {key!r}") from exc


def available_scrapers() -> list[str]:
    return sorted(SCRAPERS)
