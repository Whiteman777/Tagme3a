"""Auth endpoints. Firebase owns credentials; this API owns the profile + role."""

from fastapi import APIRouter, Depends, HTTPException, Response, status
from firebase_admin import auth as firebase_auth
from firebase_admin.exceptions import FirebaseError
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession
from starlette.concurrency import run_in_threadpool

from app.api.deps import get_current_user
from app.core.db import get_db
from app.core.security import get_firebase_app
from app.models.alerts import AnalyticsEvent
from app.models.user import User
from app.schemas.auth import AuthSyncIn, UserRead

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post(
    "/sync", response_model=UserRead, summary="Upsert local profile after Firebase sign-in"
)
async def sync_profile(
    payload: AuthSyncIn | None = None,
    user: User = Depends(get_current_user),
) -> User:
    """Called by the client once after login; optional claims can enrich the profile."""
    for field, value in (payload or AuthSyncIn()).model_dump(exclude_unset=True).items():
        if value is not None and getattr(user, field, None) in (None, ""):
            setattr(user, field, value)
    return user


@router.get("/me", response_model=UserRead, summary="Current user profile")
async def read_me(user: User = Depends(get_current_user)) -> User:
    return user


@router.delete(
    "/me",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete the current user's account and data",
)
async def delete_me(
    user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> Response:
    """Delete the Firebase identity and all user-owned records."""
    try:
        await run_in_threadpool(
            firebase_auth.delete_user,
            user.firebase_uid,
            app=get_firebase_app(),
        )
    except firebase_auth.UserNotFoundError:
        pass
    except FirebaseError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Firebase account deletion is temporarily unavailable.",
        ) from exc

    await db.execute(delete(AnalyticsEvent).where(AnalyticsEvent.user_id == user.id))
    await db.delete(user)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
