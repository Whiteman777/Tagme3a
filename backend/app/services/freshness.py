"""Deterministic 'last verified' and stale-price metadata.

A price is stale when the freshest in-stock verification is older than
``STALE_AFTER_HOURS`` or when there is no in-stock offer at all. The client must
never present a stale price as live.
"""

from collections.abc import Sequence
from datetime import UTC, datetime, timedelta
from typing import Protocol

from app.core.config import settings


class _OfferLike(Protocol):
    last_seen_at: datetime
    in_stock: bool


def as_utc(value: datetime) -> datetime:
    return value if value.tzinfo is not None else value.replace(tzinfo=UTC)


def latest_verification(offers: Sequence[_OfferLike]) -> datetime | None:
    """Latest time an in-stock offer was verified; falls back to any offer."""
    in_stock = [offer for offer in offers if offer.in_stock]
    candidates = in_stock or offers
    if not candidates:
        return None
    return max(as_utc(offer.last_seen_at) for offer in candidates)


def is_stale(last_verified_at: datetime | None, *, now: datetime | None = None) -> bool:
    if last_verified_at is None:
        return True
    now = now or datetime.now(UTC)
    cutoff = now - timedelta(hours=settings.STALE_AFTER_HOURS)
    return as_utc(last_verified_at) < cutoff
