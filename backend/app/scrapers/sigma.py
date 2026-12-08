"""Sigma Computer listing-page adapter.

Sigma's public category pages are server-rendered Next.js HTML: each product card
has a titled ``/en/item?id=<slug>`` link, a ``p.font-bold`` price and a badge
container that shows ``Out Of Stock`` when needed. Parsing those cards keeps the
adapter independent of the site's internal API (which robots.txt disallows).
"""

import re
from decimal import Decimal
from urllib.parse import parse_qs, unquote, urlencode, urljoin, urlparse

from selectolax.lexbor import LexborHTMLParser

from app.scrapers.base import (
    BaseScraper,
    ScrapedListing,
    Selectors,
    image_url_from_card,
    is_in_stock,
    parse_cards,
    parse_price_egp,
    split_brand_model,
)


class SigmaScraper(BaseScraper):
    key = "sigma"
    base_url = "https://sigma-computer.com"
    web_bot_auth = True
    min_price_egp = Decimal("100")
    listings_url = f"{base_url}/en/category/9f5039de-5c80-46f3-9fe4-6e8f94189b8c"  # Laptops

    # Public, robots-allowed category/search pages. Exact product searches keep
    # high-value CPU coverage; category terms cover the rest of the component set.
    search_queries_by_category: dict[str, tuple[str, ...]] = {
        "cpu": (
            "ryzen 5 7600",
            "core i5 14600k",
            "ryzen 7 7800x3d",
            "processor",
            "ryzen 5",
            "ryzen 7",
        ),
        "gpu": ("graphics card", "geforce rtx", "radeon rx"),
        "motherboard": ("motherboard", "am5 motherboard", "intel motherboard"),
        "ram": ("ddr5", "ddr4", "desktop ram"),
        "storage": ("ssd", "nvme", "hard drive"),
        "psu": ("power supply", "650w power supply", "750w power supply"),
        "case": ("computer case", "pc case", "mid tower case"),
        "cooler": ("cpu cooler", "aio cooler", "air cooler"),
        "laptop": ("laptop", "gaming laptop", "student laptop", "professional laptop"),
        "prebuilt": ("gaming desktop", "prebuilt pc", "desktop pc"),
    }
    # Search pages report hundreds of pages; only the first few are useful for
    # catalog tracking, and each extra page is a separate robots-checked fetch.
    max_pages: int = 3
    _TOTAL_PAGES_RE = re.compile(r'\\"totalPages\\":(\d+)|"totalPages"\s*:\s*(\d+)')

    # Fallback for older saved snapshots that used simple product cards.
    selectors = Selectors(
        card="div.product-item",
        title=".product-title",
        price=".price",
        link="a",
        stock=".stock",
        external_id_attr="data-product-id",
    )

    def category_seeds(self) -> dict[str, tuple[str, ...]]:
        seeds: dict[str, tuple[str, ...]] = {"laptop": (self.listings_url,)}
        for category, queries in self.search_queries_by_category.items():
            query_urls = tuple(
                f"{self.base_url}/en/search?{urlencode({'q': query})}" for query in queries
            )
            seeds[category] = tuple(dict.fromkeys((*seeds.get(category, ()), *query_urls)))
        return seeds

    def listing_urls(self) -> list[str]:
        return super().listing_urls()

    def additional_pages(self, html: str, *, url: str) -> list[str]:
        """Follow the server-rendered ``totalPages`` hint, capped per seed URL."""
        match = self._TOTAL_PAGES_RE.search(html)
        if match is None:
            return []
        total = int(match.group(1) or match.group(2))
        try:
            current = int(parse_qs(urlparse(url).query).get("page", ["1"])[0])
        except ValueError:
            current = 1
        last = min(total, self.max_pages)
        return [self.page_url(url, page) for page in range(current + 1, last + 1)]

    def parse(self, html: str, *, url: str) -> list[ScrapedListing]:
        page_url = url or self.listings_url
        listings = self._parse_product_cards(html, page_url=page_url)
        if listings:
            return listings
        return parse_cards(
            html,
            self.selectors,
            base_url=self.base_url,
            page_url=page_url,
            min_price_egp=self.min_price_egp,
        )

    @staticmethod
    def _card_for(anchor):
        """Walk up from a title link to the card that owns its price badge."""
        node = anchor
        price_card = None
        for _ in range(8):
            node = node.parent
            if node is None:
                return None
            if node.css_first("p.font-bold") is not None:
                price_card = node
                if node.css_first("img") is not None:
                    return node
        return price_card

    def _parse_product_cards(self, html: str, *, page_url: str) -> list[ScrapedListing]:
        document = LexborHTMLParser(html)
        listings: list[ScrapedListing] = []
        seen: set[str] = set()

        for anchor in document.css('a[title][href*="/en/item?id="]'):
            href = anchor.attributes.get("href", "")
            if not href:
                continue
            external_id = unquote(parse_qs(urlparse(href).query).get("id", [""])[0])
            if not external_id or external_id in seen:
                continue

            card = self._card_for(anchor)
            if card is None:
                continue
            price_node = card.css_first("p.font-bold")
            if price_node is None:
                continue
            price = parse_price_egp(price_node.text(strip=True))
            if price is None or price < self.min_price_egp:
                continue

            title = anchor.attributes.get("title") or anchor.text(strip=True)
            if not title:
                continue
            badge = card.css_first("#badges-container")
            badges_text = badge.text(strip=True) if badge is not None else None
            compare_node = card.css_first("p.line-through")
            brand, model = split_brand_model(title)
            raw = {"title": title, "price": price_node.text(strip=True)}
            if compare_node is not None:
                raw["compare_at"] = compare_node.text(strip=True)
            if badges_text:
                raw["badges"] = badges_text

            seen.add(external_id)
            listings.append(
                ScrapedListing(
                    external_id=external_id,
                    title=title,
                    url=urljoin(page_url, href),
                    price_egp=price,
                    in_stock=is_in_stock(badges_text),
                    brand=brand,
                    model=model,
                    image_url=image_url_from_card(card, page_url=page_url),
                    raw=raw,
                )
            )

        return listings
