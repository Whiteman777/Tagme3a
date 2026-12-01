"""M6 tests: alert CRUD, FCM emission, device tokens, analytics and mock parity."""

from collections.abc import AsyncGenerator, Sequence
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.mock_main import create_app
from app.models.alerts import AlertMode, DevicePlatform, DeviceToken, PriceAlert
from app.models.catalog import Merchant, Offer, PriceHistory, Product, ProductCategory
from app.models.user import User
from app.services.alerts import (
    AlertTargetError,
    get_alert,
    notify_price_drops,
    price_drop_percent,
    register_device_token,
    validate_mode,
)
from app.services.notifications import PushMessage, PushResult

AUTH_HEADERS = {"Authorization": "Bearer test-firebase-token"}


@dataclass
class FakePushSender:
    """Records push calls without contacting Firebase."""

    results: list[PushResult] | None = None
    calls: list[tuple[list[str], PushMessage]] | None = None

    def __post_init__(self) -> None:
        self.results = self.results if self.results is not None else []
        self.calls = self.calls if self.calls is not None else []

    async def send(self, tokens: Sequence[str], message: PushMessage) -> PushResult:
        self.calls.append((list(tokens), message))  # type: ignore[union-attr]
        if self.results:
            return self.results.pop(0)
        return PushResult(sent=len(tokens), failed=0)


@pytest.fixture
async def mock_client() -> AsyncGenerator[AsyncClient, None]:
    transport = ASGITransport(app=create_app())
    async with AsyncClient(
        transport=transport,
        base_url="http://mock",
        headers=AUTH_HEADERS,
    ) as client:
        yield client


async def _seed_priced_product(
    db: AsyncSession,
    *,
    slug: str = "alert-phone",
    price: Decimal = Decimal("900.00"),
    previous: Decimal = Decimal("1000.00"),
    mode: AlertMode = AlertMode.ANY_DROP,
    target: Decimal | None = None,
    firebase_uid: str = "alert-owner",
) -> tuple[PriceAlert, Offer]:
    user = User(firebase_uid=firebase_uid, email=f"{firebase_uid}@example.com")
    merchant = Merchant(
        key=f"merchant-{slug}",
        name="Test merchant",
        base_url="https://example.test",
        adapter_key="test",
    )
    product = Product(
        slug=slug,
        category=ProductCategory.LAPTOP,
        brand="Test",
        model="Alert",
        name="Alert test laptop",
        name_ar="لابتوب اختبار",
        specs={},
        is_active=True,
    )
    db.add_all([user, merchant, product])
    await db.flush()

    now = datetime.now(UTC)
    offer = Offer(
        product_id=product.id,
        merchant_id=merchant.id,
        url=f"https://example.test/{slug}",
        price_egp=price,
        in_stock=True,
        match_confidence=Decimal("0.95"),
        last_seen_at=now,
        first_seen_at=now - timedelta(days=1),
    )
    db.add(offer)
    await db.flush()
    db.add(
        PriceHistory(
            offer_id=offer.id,
            price_egp=previous,
            in_stock=True,
            source="test",
            captured_at=now - timedelta(hours=1),
        )
    )
    alert = PriceAlert(
        user_id=user.id,
        product_id=product.id,
        mode=mode,
        target_price_egp=target,
        is_active=True,
    )
    db.add(alert)
    await db.commit()
    await db.refresh(alert)
    await db.refresh(offer)
    return alert, offer


def test_price_drop_percent_math() -> None:
    history = [Decimal("100000"), Decimal("95000")]
    assert price_drop_percent(Decimal("90000"), history) == 10.0
    assert price_drop_percent(Decimal("85000"), history) == 15.0
    assert price_drop_percent(Decimal("100000"), history) == 0.0
    assert price_drop_percent(Decimal("50000"), []) == 0.0
    assert price_drop_percent(Decimal("50000"), [Decimal("0")]) == 0.0


def test_validate_mode() -> None:
    validate_mode(AlertMode.ANY_DROP, None)
    validate_mode(AlertMode.TARGET_PRICE, Decimal("50000"))

    with pytest.raises(AlertTargetError):
        validate_mode(AlertMode.TARGET_PRICE, None)

    with pytest.raises(AlertTargetError):
        validate_mode(AlertMode.ANY_DROP, Decimal("50000"))


async def test_mock_alert_crud_device_tokens_analytics(mock_client: AsyncClient) -> None:
    products = await mock_client.get(
        "/api/v1/products", params={"category": "laptop", "page_size": 1}
    )
    laptop_id = products.json()["items"][0]["id"]

    created = await mock_client.post(
        "/api/v1/alerts",
        json={"product_id": laptop_id, "mode": "any_drop"},
    )
    assert created.status_code == 201, created.text
    alert = created.json()
    assert alert["product_id"] == laptop_id
    assert alert["mode"] == "any_drop"
    assert alert["target_price_egp"] is None
    assert alert["is_active"] is True
    assert alert["current_price_egp"] is not None
    assert alert["merchant_key"] is not None
    assert alert["last_checked_at"] is not None
    alert_id = alert["id"]

    listed = await mock_client.get("/api/v1/alerts")
    assert listed.status_code == 200
    assert [row["id"] for row in listed.json()] == [alert_id]

    updated = await mock_client.patch(
        f"/api/v1/alerts/{alert_id}",
        json={"mode": "target_price", "target_price_egp": "50000"},
    )
    assert updated.status_code == 200, updated.text
    assert updated.json()["mode"] == "target_price"
    assert Decimal(updated.json()["target_price_egp"]) == Decimal("50000")

    disabled = await mock_client.patch(f"/api/v1/alerts/{alert_id}", json={"is_active": False})
    assert disabled.json()["is_active"] is False
    reactivated = await mock_client.patch(f"/api/v1/alerts/{alert_id}", json={"is_active": True})
    assert reactivated.json()["is_active"] is True

    invalid = await mock_client.patch(
        f"/api/v1/alerts/{alert_id}",
        json={"mode": "target_price", "target_price_egp": None},
    )
    assert invalid.status_code == 422

    token_reg = await mock_client.post(
        "/api/v1/device-tokens",
        json={"token": "mock-fcm-token", "platform": "android"},
    )
    assert token_reg.status_code == 201, token_reg.text
    token = token_reg.json()
    assert token["token"] == "mock-fcm-token"
    assert token["platform"] == "android"
    assert token["is_active"] is True

    tokens = await mock_client.get("/api/v1/device-tokens")
    assert [row["id"] for row in tokens.json()] == [token["id"]]

    event = await mock_client.post(
        "/api/v1/analytics/events",
        json={
            "name": "product_view",
            "platform": "android",
            "app_version": "1.0.0",
            "properties": {"product_id": str(laptop_id), "source": "search"},
        },
    )
    assert event.status_code == 201, event.text
    assert event.json()["properties"]["product_id"] == str(laptop_id)

    too_many = await mock_client.post(
        "/api/v1/analytics/events",
        json={
            "name": "product_view",
            "properties": {f"key{i}": "value" for i in range(25)},
        },
    )
    assert too_many.status_code == 422

    assert (await mock_client.delete(f"/api/v1/device-tokens/{token['id']}")).status_code == 204
    assert (await mock_client.delete(f"/api/v1/alerts/{alert_id}")).status_code == 204
    assert (await mock_client.get("/api/v1/alerts")).json() == []


async def test_mock_owner_isolation() -> None:
    app = create_app()
    async with AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://mock",
        headers={"Authorization": "Bearer user-a"},
    ) as user_a:
        products = await user_a.get(
            "/api/v1/products", params={"category": "laptop", "page_size": 1}
        )
        created = await user_a.post(
            "/api/v1/alerts",
            json={"product_id": products.json()["items"][0]["id"], "mode": "any_drop"},
        )
        assert created.status_code == 201

    async with AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://mock",
        headers={"Authorization": "Bearer user-b"},
    ) as user_b:
        listed = await user_b.get("/api/v1/alerts")
        assert listed.status_code == 200
        assert listed.json() == []


async def test_real_api_alert_lifecycle(client: AsyncClient, seeded: None) -> None:
    products = await client.get(
        "/api/v1/products",
        params={"category": "laptop", "page_size": 1},
        headers=AUTH_HEADERS,
    )
    laptop_id = products.json()["items"][0]["id"]

    created = await client.post(
        "/api/v1/alerts",
        headers=AUTH_HEADERS,
        json={"product_id": laptop_id, "mode": "any_drop"},
    )
    assert created.status_code == 201, created.text
    alert = created.json()
    assert alert["current_price_egp"] is not None
    assert alert["merchant_key"] is not None
    assert alert["last_checked_at"] is not None
    assert alert["is_stale"] is False

    conflict = await client.post(
        "/api/v1/alerts",
        headers=AUTH_HEADERS,
        json={"product_id": laptop_id, "mode": "any_drop"},
    )
    assert conflict.status_code == 409

    patched = await client.patch(
        f"/api/v1/alerts/{alert['id']}",
        headers=AUTH_HEADERS,
        json={"mode": "target_price", "target_price_egp": "1000"},
    )
    assert patched.status_code == 200, patched.text
    assert patched.json()["target_price_egp"] == "1000.00"

    tokens = await client.post(
        "/api/v1/device-tokens",
        headers=AUTH_HEADERS,
        json={"token": "real-fcm-token", "platform": "ios"},
    )
    assert tokens.status_code == 201, tokens.text
    assert (await client.get("/api/v1/device-tokens", headers=AUTH_HEADERS)).json()

    event = await client.post(
        "/api/v1/analytics/events",
        headers=AUTH_HEADERS,
        json={"name": "alert_created", "platform": "ios"},
    )
    assert event.status_code == 201, event.text
    assert event.json()["name"] == "alert_created"

    assert (
        await client.delete(f"/api/v1/device-tokens/{tokens.json()['id']}", headers=AUTH_HEADERS)
    ).status_code == 204
    assert (
        await client.delete(f"/api/v1/alerts/{alert['id']}", headers=AUTH_HEADERS)
    ).status_code == 204
    assert (await client.get("/api/v1/alerts", headers=AUTH_HEADERS)).json() == []


async def test_device_token_upsert_follows_latest_user(db: AsyncSession) -> None:
    first = User(firebase_uid="first-user")
    second = User(firebase_uid="second-user")
    db.add_all([first, second])
    await db.flush()

    row = await register_device_token(
        db, first, token="shared-installation", platform=DevicePlatform.ANDROID
    )
    updated = await register_device_token(
        db, second, token="shared-installation", platform=DevicePlatform.IOS
    )

    assert updated.id == row.id
    assert updated.user_id == second.id
    assert updated.platform == DevicePlatform.IOS
    assert updated.is_active is True


async def test_get_alert_is_owner_scoped(db: AsyncSession) -> None:
    alert, _ = await _seed_priced_product(db)
    owner = await db.get(User, alert.user_id)
    assert owner is not None
    stranger = User(firebase_uid="stranger")
    db.add(stranger)
    await db.flush()

    assert await get_alert(db, owner, alert.id) is not None
    assert await get_alert(db, stranger, alert.id) is None


async def test_notify_price_drops_emits_once_per_new_low(db: AsyncSession) -> None:
    alert, offer = await _seed_priced_product(db)
    db.add(
        DeviceToken(
            user_id=alert.user_id,
            token="fcm-token-1",
            platform=DevicePlatform.ANDROID,
            is_active=True,
        )
    )
    await db.commit()

    sender = FakePushSender()
    now = datetime.now(UTC)
    result = await notify_price_drops(db, sender=sender, now=now)

    assert result.alerts_checked == 1
    assert result.alerts_triggered == 1
    assert result.notifications_emitted == 1
    assert result.push_sent == 1
    assert sender.calls[0][0] == ["fcm-token-1"]  # type: ignore[index]
    assert sender.calls[0][1].data["product_id"] == str(alert.product_id)  # type: ignore[index]
    await db.refresh(alert)
    assert alert.last_notified_price_egp == Decimal("900.00")
    assert alert.last_notified_at is not None
    assert alert.last_notified_at.replace(tzinfo=UTC) == now

    repeated = await notify_price_drops(db, sender=sender, now=now)
    assert repeated.notifications_emitted == 0

    offer.price_egp = Decimal("800.00")
    db.add(
        PriceHistory(
            offer_id=offer.id,
            price_egp=Decimal("800.00"),
            in_stock=True,
            source="test",
            captured_at=now,
        )
    )
    await db.commit()
    lowered = await notify_price_drops(db, sender=sender, now=now)
    assert lowered.notifications_emitted == 1


async def test_notify_price_drops_target_mode(db: AsyncSession) -> None:
    await _seed_priced_product(
        db,
        slug="target-phone",
        price=Decimal("900.00"),
        previous=Decimal("900.00"),
        mode=AlertMode.TARGET_PRICE,
        target=Decimal("950.00"),
        firebase_uid="target-owner",
    )
    sender = FakePushSender()
    result = await notify_price_drops(db, sender=sender)
    assert result.notifications_emitted == 1
    assert "هدفك" in sender.calls[0][1].body  # type: ignore[index]


async def test_notify_price_drops_deactivates_invalid_tokens(db: AsyncSession) -> None:
    alert, _ = await _seed_priced_product(
        db,
        slug="invalid-token-phone",
        firebase_uid="invalid-token-owner",
    )
    db.add_all(
        [
            DeviceToken(
                user_id=alert.user_id,
                token="stale-token",
                platform=DevicePlatform.ANDROID,
                is_active=True,
            ),
            DeviceToken(
                user_id=alert.user_id,
                token="live-token",
                platform=DevicePlatform.IOS,
                is_active=True,
            ),
        ]
    )
    await db.commit()

    sender = FakePushSender(results=[PushResult(sent=1, failed=1, invalid_tokens=("stale-token",))])
    result = await notify_price_drops(db, sender=sender)

    assert result.push_sent == 1
    assert result.push_failed == 1
    assert result.tokens_deactivated == 1
    rows = (await db.scalars(select(DeviceToken))).all()
    states = {row.token: row.is_active for row in rows}
    assert states["stale-token"] is False
    assert states["live-token"] is True


async def test_mock_catalog_exposes_stale_metadata(mock_client: AsyncClient) -> None:
    response = await mock_client.get(
        "/api/v1/products", params={"category": "laptop", "page_size": 5}
    )
    assert response.status_code == 200
    for item in response.json()["items"]:
        assert "last_verified_at" in item
        assert "is_stale" in item


async def test_mock_unverified_product_is_stale() -> None:
    app = create_app()
    product = next(
        product for product in app.state.mock.products if product.category.value == "laptop"
    )
    product.offers = []

    async with AsyncClient(
        transport=ASGITransport(app=app), base_url="http://mock", headers=AUTH_HEADERS
    ) as client:
        response = await client.get(f"/api/v1/products/{product.slug}")

    assert response.status_code == 200
    assert response.json()["is_stale"] is True
    assert response.json()["last_verified_at"] is None
