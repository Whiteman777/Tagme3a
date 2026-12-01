"""Owner-scoped price alerts and FCM device-token registration."""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.db import get_db
from app.models.alerts import DeviceToken, PriceAlert
from app.models.user import User
from app.schemas.alerts import (
    AlertCreate,
    AlertRead,
    AlertUpdate,
    DeviceTokenRead,
    DeviceTokenRegister,
)
from app.services.alerts import (
    AlertConflictError,
    AlertProductNotFoundError,
    AlertTargetError,
    alert_to_read,
    create_alert,
    delete_alert,
    delete_device_token,
    get_alert,
    get_device_token,
    list_alerts,
    list_device_tokens,
    register_device_token,
    update_alert,
)

router = APIRouter(tags=["alerts"])


async def _alert_or_404(db: AsyncSession, user: User, alert_id: int) -> PriceAlert:
    row = await get_alert(db, user, alert_id)
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Alert not found")
    return row


def _target_error(exc: AlertTargetError) -> HTTPException:
    return HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail=str(exc))


@router.post(
    "/alerts",
    response_model=AlertRead,
    status_code=status.HTTP_201_CREATED,
    summary="Subscribe to a price-drop alert",
)
async def create_alert_endpoint(
    data: AlertCreate,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> AlertRead:
    try:
        row = await create_alert(db, user, data)
    except AlertProductNotFoundError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc)) from exc
    except AlertConflictError as exc:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=str(exc)) from exc
    except AlertTargetError as exc:
        raise _target_error(exc) from exc
    return await alert_to_read(db, row)


@router.get(
    "/alerts",
    response_model=list[AlertRead],
    summary="List the current user's price alerts",
)
async def list_alerts_endpoint(
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> list[AlertRead]:
    rows = await list_alerts(db, user)
    return [await alert_to_read(db, row) for row in rows]


@router.patch(
    "/alerts/{alert_id}",
    response_model=AlertRead,
    summary="Change the mode, target or enabled state of an alert",
)
async def update_alert_endpoint(
    alert_id: int,
    data: AlertUpdate,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> AlertRead:
    row = await _alert_or_404(db, user, alert_id)
    try:
        row = await update_alert(db, row, data)
    except AlertTargetError as exc:
        raise _target_error(exc) from exc
    return await alert_to_read(db, row)


@router.delete(
    "/alerts/{alert_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete one of the current user's alerts",
)
async def delete_alert_endpoint(
    alert_id: int,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> None:
    row = await _alert_or_404(db, user, alert_id)
    await delete_alert(db, row)


@router.post(
    "/device-tokens",
    response_model=DeviceTokenRead,
    status_code=status.HTTP_201_CREATED,
    summary="Register or refresh an FCM registration token",
)
async def register_device_token_endpoint(
    data: DeviceTokenRegister,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> DeviceToken:
    return await register_device_token(db, user, token=data.token, platform=data.platform)


@router.get(
    "/device-tokens",
    response_model=list[DeviceTokenRead],
    summary="List the current user's device tokens",
)
async def list_device_tokens_endpoint(
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> list[DeviceToken]:
    return await list_device_tokens(db, user)


@router.delete(
    "/device-tokens/{token_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Remove one of the current user's device tokens",
)
async def delete_device_token_endpoint(
    token_id: int,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> None:
    row = await get_device_token(db, user, token_id)
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Device token not found")
    await delete_device_token(db, row)
