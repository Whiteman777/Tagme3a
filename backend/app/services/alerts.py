"""Owner-scoped alert CRUD and deterministic price-drop notification."""

from __future__ import annotations

from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.logging import logger
from app.models.alerts import AlertMode, DeviceToken, PriceAlert
from app.models.catalog import Offer, PriceHistory, Product
from app.models.user import User
from app.schemas.alerts import (
    AlertCreate,
    AlertRead,
    AlertUpdate,
)
from app.services.freshness import is_stale, latest_verification
from app.services.notifications import (
    PushMessage,
    PushSender,
    get_push_sender,
)
from app.services.pricing import rank_offers

ALERT_HISTORY_POINTS = 50


class AlertProductNotFoundError(ValueError):
    """The requested product does not exist or is not active."""


class AlertConflictError(ValueError):
    """A user already watches this product."""


class AlertTargetError(ValueError):
    """The alert mode and threshold are inconsistent."""


@dataclass(frozen=True)
class PriceDropResult:
    alerts_checked: int = 0
    alerts_triggered: int = 0
    notifications_emitted: int = 0
    push_sent: int = 0
    push_failed: int = 0
    tokens_deactivated: int = 0


def price_drop_percent(current: Decimal, prices: Iterable[Decimal]) -> float:
    """Largest fall from the observed high, rounded to one decimal place."""
    positive = [price for price in prices if price > 0]
    if not positive:
        return 0.0
    high = max(positive)
    if high <= current:
        return 0.0
    return round(float((high - current) / high * 100), 1)


def validate_mode(mode: AlertMode, target_price_egp: Decimal | None) -> None:
    if mode == AlertMode.TARGET_PRICE and target_price_egp is None:
        raise AlertTargetError("target_price_egp is required when mode is target_price")
    if mode == AlertMode.ANY_DROP and target_price_egp is not None:
        raise AlertTargetError("target_price_egp is only valid when mode is target_price")


async def _product(db: AsyncSession, product_id: int) -> Product | None:
    stmt = (
        select(Product)
        .where(Product.id == product_id, Product.is_active.is_(True))
        .options(selectinload(Product.offers).selectinload(Offer.merchant))
    )
    return await db.scalar(stmt)


def _to_read(row: PriceAlert, product: Product, history: Sequence[Decimal]) -> AlertRead:
    offers = list(product.offers)
    best, _ = rank_offers(offers, product_category=product.category)
    last_verified = latest_verification(offers)
    current = best.price_egp if best else None
    merchant = getattr(best, "merchant", None) if best else None
    return AlertRead(
        id=row.id,
        product_id=product.id,
        product_slug=product.slug,
        product_name=product.name,
        product_name_ar=product.name_ar,
        image_url=product.image_url,
        mode=row.mode,
        target_price_egp=row.target_price_egp,
        current_price_egp=current,
        merchant_key=getattr(merchant, "key", None),
        offer_url=best.url if best else None,
        drop_percent=(price_drop_percent(current, history) if current is not None else 0.0),
        last_checked_at=last_verified,
        is_stale=is_stale(last_verified),
        is_active=row.is_active,
        last_notified_at=row.last_notified_at,
        last_notified_price_egp=row.last_notified_price_egp,
        created_at=row.created_at,
        updated_at=row.updated_at,
    )


async def _history_prices(db: AsyncSession, offer: Offer | None) -> list[Decimal]:
    if offer is None:
        return []
    rows = await db.scalars(
        select(PriceHistory.price_egp)
        .where(PriceHistory.offer_id == offer.id)
        .order_by(PriceHistory.captured_at.desc())
        .limit(ALERT_HISTORY_POINTS)
    )
    return list(rows)


async def alert_to_read(db: AsyncSession, row: PriceAlert) -> AlertRead:
    product = await db.scalar(
        select(Product)
        .where(Product.id == row.product_id)
        .options(selectinload(Product.offers).selectinload(Offer.merchant))
    )
    if product is None:
        raise AlertProductNotFoundError("The watched product no longer exists.")
    best, _ = rank_offers(
        list(product.offers), product_category=product.category
    )
    history = await _history_prices(db, best)
    return _to_read(row, product, history)


async def create_alert(db: AsyncSession, user: User, data: AlertCreate) -> PriceAlert:
    product = await _product(db, data.product_id)
    if product is None:
        raise AlertProductNotFoundError("Product not found.")
    existing = await db.scalar(
        select(PriceAlert).where(
            PriceAlert.user_id == user.id,
            PriceAlert.product_id == data.product_id,
        )
    )
    if existing is not None:
        raise AlertConflictError("You already watch this product.")

    validate_mode(data.mode, data.target_price_egp)
    row = PriceAlert(
        user_id=user.id,
        product_id=data.product_id,
        mode=data.mode,
        target_price_egp=data.target_price_egp,
        is_active=True,
    )
    db.add(row)
    await db.flush()
    await db.refresh(row)
    return row


async def list_alerts(db: AsyncSession, user: User, *, limit: int = 100) -> list[PriceAlert]:
    stmt = (
        select(PriceAlert)
        .where(PriceAlert.user_id == user.id)
        .order_by(PriceAlert.created_at.desc(), PriceAlert.id.desc())
        .limit(limit)
    )
    return list((await db.scalars(stmt)).all())


async def get_alert(db: AsyncSession, user: User, alert_id: int) -> PriceAlert | None:
    return await db.scalar(
        select(PriceAlert).where(
            PriceAlert.id == alert_id,
            PriceAlert.user_id == user.id,
        )
    )


async def update_alert(db: AsyncSession, row: PriceAlert, data: AlertUpdate) -> PriceAlert:
    fields = data.model_dump(exclude_unset=True)
    mode = fields.get("mode", row.mode)
    target = fields.get("target_price_egp", row.target_price_egp)
    if "mode" in fields and "target_price_egp" not in fields:
        target = None if mode == AlertMode.ANY_DROP else row.target_price_egp
    validate_mode(mode, target)

    row.mode = mode
    row.target_price_egp = target
    if "is_active" in fields and fields["is_active"] is not None:
        row.is_active = bool(fields["is_active"])
    await db.flush()
    await db.refresh(row)
    return row


async def delete_alert(db: AsyncSession, row: PriceAlert) -> None:
    await db.delete(row)
    await db.flush()


async def register_device_token(
    db: AsyncSession,
    user: User,
    *,
    token: str,
    platform,
) -> DeviceToken:
    """Upsert by token so a shared device follows the latest signed-in user."""
    row = await db.scalar(select(DeviceToken).where(DeviceToken.token == token))
    if row is None:
        row = DeviceToken(user_id=user.id, token=token, platform=platform, is_active=True)
        db.add(row)
    else:
        row.user_id = user.id
        row.platform = platform
        row.is_active = True
    await db.flush()
    await db.refresh(row)
    return row


async def list_device_tokens(db: AsyncSession, user: User) -> list[DeviceToken]:
    stmt = (
        select(DeviceToken)
        .where(DeviceToken.user_id == user.id)
        .order_by(DeviceToken.created_at.desc(), DeviceToken.id.desc())
    )
    return list((await db.scalars(stmt)).all())


async def get_device_token(db: AsyncSession, user: User, token_id: int) -> DeviceToken | None:
    return await db.scalar(
        select(DeviceToken).where(
            DeviceToken.id == token_id,
            DeviceToken.user_id == user.id,
        )
    )


async def delete_device_token(db: AsyncSession, row: DeviceToken) -> None:
    await db.delete(row)
    await db.flush()


async def _previous_price(db: AsyncSession, alert: PriceAlert, offer: Offer) -> Decimal | None:
    previous = await db.scalar(
        select(PriceHistory.price_egp)
        .where(
            PriceHistory.offer_id == offer.id,
            PriceHistory.price_egp != offer.price_egp,
        )
        .order_by(PriceHistory.captured_at.desc())
        .limit(1)
    )
    if previous is not None:
        return previous
    if alert.last_notified_price_egp is not None:
        return alert.last_notified_price_egp
    return None


def _should_notify(
    alert: PriceAlert,
    current: Decimal,
    previous: Decimal | None,
) -> bool:
    if alert.last_notified_price_egp is not None and current >= alert.last_notified_price_egp:
        return False
    if alert.mode == AlertMode.TARGET_PRICE:
        return alert.target_price_egp is not None and current <= alert.target_price_egp
    return previous is not None and current < previous


def _message(
    alert: PriceAlert,
    product: Product,
    current: Decimal,
    previous: Decimal | None,
) -> PushMessage:
    name = product.name_ar or product.name
    reference = previous if previous is not None and previous > current else None
    if reference is not None:
        drop = price_drop_percent(current, [reference])
        body = f"السعر الآن {current:,.0f} ج.م بدل {reference:,.0f} ج.م (−{drop:.0f}%)."
    elif alert.target_price_egp is not None:
        body = f"السعر الآن {current:,.0f} ج.م ووصل لهدفك."
    else:
        body = f"السعر الآن {current:,.0f} ج.م."
    return PushMessage(
        title=f"انخفض سعر {name}",
        body=body,
        data={
            "type": "price_drop",
            "alert_id": str(alert.id),
            "product_id": str(product.id),
            "product_slug": product.slug,
            "price_egp": str(current),
            "previous_price_egp": "" if previous is None else str(previous),
        },
    )


async def notify_price_drops(
    db: AsyncSession,
    *,
    sender: PushSender | None = None,
    now: datetime | None = None,
) -> PriceDropResult:
    """Emit at most one notification per alert for each new lower price."""
    now = now or datetime.now(UTC)
    sender = sender or get_push_sender()

    stmt = (
        select(PriceAlert, Product)
        .join(Product, Product.id == PriceAlert.product_id)
        .where(PriceAlert.is_active.is_(True), Product.is_active.is_(True))
        .options(selectinload(Product.offers).selectinload(Offer.merchant))
        .order_by(PriceAlert.id)
    )
    rows = (await db.execute(stmt)).all()

    user_ids = {alert.user_id for alert, _ in rows}
    tokens_by_user: dict[int, list[DeviceToken]] = {user_id: [] for user_id in user_ids}
    if user_ids:
        tokens = (
            await db.scalars(
                select(DeviceToken).where(
                    DeviceToken.user_id.in_(user_ids),
                    DeviceToken.is_active.is_(True),
                )
            )
        ).all()
        for token in tokens:
            tokens_by_user[token.user_id].append(token)

    checked = triggered = emitted = sent = failed = deactivated = 0
    for alert, product in rows:
        checked += 1
        best, _ = rank_offers(
            list(product.offers), product_category=product.category
        )
        if best is None:
            continue
        current = best.price_egp
        previous = await _previous_price(db, alert, best)
        if not _should_notify(alert, current, previous):
            continue

        triggered += 1
        user_tokens = tokens_by_user.get(alert.user_id, [])
        result = await sender.send(
            [token.token for token in user_tokens],
            _message(alert, product, current, previous),
        )
        sent += result.sent
        failed += result.failed
        if result.invalid_tokens:
            invalid = set(result.invalid_tokens)
            for token in user_tokens:
                if token.token in invalid and token.is_active:
                    token.is_active = False
                    deactivated += 1

        alert.last_notified_at = now
        alert.last_notified_price_egp = current
        emitted += 1

    await db.commit()
    logger.info(
        "price_drop_notify_complete",
        alerts_checked=checked,
        alerts_triggered=triggered,
        notifications_emitted=emitted,
        push_sent=sent,
        push_failed=failed,
        tokens_deactivated=deactivated,
    )
    return PriceDropResult(
        alerts_checked=checked,
        alerts_triggered=triggered,
        notifications_emitted=emitted,
        push_sent=sent,
        push_failed=failed,
        tokens_deactivated=deactivated,
    )
