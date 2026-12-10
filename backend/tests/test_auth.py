"""M1 auth tests (Firebase token verification is dependency-overridden)."""
from httpx import AsyncClient
from sqlalchemy import select

from app.models.alerts import AnalyticsEvent
from app.models.user import User, UserRole


async def test_me_creates_user_on_first_call(client: AsyncClient) -> None:
    response = await client.get("/api/v1/auth/me")
    assert response.status_code == 200
    body = response.json()
    assert body["email"] == "tester@example.com"
    assert body["role"] == UserRole.USER.value
    assert body["id"] > 0


async def test_auth_sync_enriches_missing_fields(client: AsyncClient) -> None:
    first = await client.get("/api/v1/auth/me")
    assert first.status_code == 200

    response = await client.post(
        "/api/v1/auth/sync",
        json={"display_name": "Test User", "phone": "+201234567890"},
    )
    assert response.status_code == 200
    assert response.json()["display_name"] == "Test User"
    assert response.json()["phone"] == "+201234567890"


async def test_delete_me_removes_firebase_and_local_user(
    client: AsyncClient,
    db,
    monkeypatch,
) -> None:
    from app.api.v1 import auth

    deleted_uids: list[str] = []
    monkeypatch.setattr(auth, "get_firebase_app", lambda: object())
    monkeypatch.setattr(
        auth.firebase_auth,
        "delete_user",
        lambda uid, app: deleted_uids.append(uid),
    )
    await client.get("/api/v1/auth/me")
    user = await db.scalar(
        select(User).where(User.firebase_uid == "test-firebase-uid")
    )
    assert user is not None
    db.add(AnalyticsEvent(user_id=user.id, name="test_event"))
    await db.commit()

    response = await client.delete("/api/v1/auth/me")

    assert response.status_code == 204
    assert deleted_uids == ["test-firebase-uid"]
    assert await db.scalar(
        select(User).where(User.firebase_uid == "test-firebase-uid")
    ) is None
    assert await db.scalar(select(AnalyticsEvent)) is None
