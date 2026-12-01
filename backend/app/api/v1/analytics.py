"""First-party product analytics events (no third-party SDK required)."""

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.db import get_db
from app.models.alerts import AnalyticsEvent
from app.models.user import User
from app.schemas.alerts import AnalyticsEventCreate, AnalyticsEventRead

router = APIRouter(prefix="/analytics", tags=["analytics"])


@router.post(
    "/events",
    response_model=AnalyticsEventRead,
    status_code=status.HTTP_201_CREATED,
    summary="Record one product analytics event",
)
async def record_event(
    data: AnalyticsEventCreate,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> AnalyticsEvent:
    row = AnalyticsEvent(
        user_id=user.id,
        name=data.name.value,
        platform=data.platform,
        app_version=data.app_version,
        properties=data.properties,
    )
    db.add(row)
    await db.flush()
    await db.refresh(row)
    return row
