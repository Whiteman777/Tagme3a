"""Deterministic PC builder endpoints and saved builds."""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.db import get_db
from app.models.builder import SavedBuild
from app.models.user import User
from app.schemas.builder import (
    BuildOptimizeRequest,
    BuildOptimizeResponse,
    BuildReport,
    BuildValidateRequest,
    SavedBuildCreate,
    SavedBuildRead,
    SavedBuildUpdate,
)
from app.services.builder import (
    BuilderSelectionError,
    optimize_builds,
    validate_selection,
)
from app.services.builds import (
    BuildNotSavableError,
    create_saved_build,
    current_report,
    delete_saved_build,
    get_saved_build,
    list_saved_builds,
    report_from_result,
    to_read,
    update_saved_build,
)

router = APIRouter(prefix="/builder", tags=["builder"])


@router.post(
    "/validate",
    response_model=BuildReport,
    summary="Check a selection for compatibility and price it",
)
async def validate_build(
    data: BuildValidateRequest,
    db: AsyncSession = Depends(get_db),
) -> BuildReport:
    try:
        result = await validate_selection(db, data.product_ids)
    except BuilderSelectionError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail=str(exc)
        ) from exc
    return report_from_result(result)


@router.post(
    "/optimize",
    response_model=BuildOptimizeResponse,
    summary="Suggest compatible builds inside a budget",
)
async def optimize_build(
    data: BuildOptimizeRequest,
    db: AsyncSession = Depends(get_db),
) -> BuildOptimizeResponse:
    results = await optimize_builds(
        db,
        budget_egp=data.budget_egp,
        use_case=data.use_case,
        max_results=data.max_results,
    )
    return BuildOptimizeResponse(
        budget_egp=data.budget_egp,
        use_case=data.use_case,
        builds=[report_from_result(result) for result in results],
    )


async def _saved_build_or_404(db: AsyncSession, user: User, build_id: int) -> SavedBuild:
    row = await get_saved_build(db, user, build_id)
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Saved build not found")
    return row


def _selection_error(exc: Exception) -> HTTPException:
    return HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail=str(exc))


@router.post(
    "/builds",
    response_model=SavedBuildRead,
    status_code=status.HTTP_201_CREATED,
    summary="Save a complete compatible build",
)
async def save_build(
    data: SavedBuildCreate,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> SavedBuildRead:
    try:
        row = await create_saved_build(db, user, data)
    except (BuilderSelectionError, BuildNotSavableError) as exc:
        raise _selection_error(exc) from exc
    return SavedBuildRead(**to_read(row, await current_report(db, row)))


@router.get(
    "/builds",
    response_model=list[SavedBuildRead],
    summary="List the current user's saved builds",
)
async def list_builds(
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> list[SavedBuildRead]:
    rows = await list_saved_builds(db, user)
    return [SavedBuildRead(**to_read(row, await current_report(db, row))) for row in rows]


@router.get(
    "/builds/{build_id}",
    response_model=SavedBuildRead,
    summary="Read one saved build with live pricing",
)
async def read_build(
    build_id: int,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> SavedBuildRead:
    row = await _saved_build_or_404(db, user, build_id)
    return SavedBuildRead(**to_read(row, await current_report(db, row)))


@router.patch(
    "/builds/{build_id}",
    response_model=SavedBuildRead,
    summary="Rename or replace the components of a saved build",
)
async def patch_build(
    build_id: int,
    data: SavedBuildUpdate,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> SavedBuildRead:
    row = await _saved_build_or_404(db, user, build_id)
    try:
        row = await update_saved_build(db, row, data)
    except (BuilderSelectionError, BuildNotSavableError) as exc:
        raise _selection_error(exc) from exc
    return SavedBuildRead(**to_read(row, await current_report(db, row)))


@router.delete(
    "/builds/{build_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete one of the current user's saved builds",
)
async def remove_build(
    build_id: int,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> None:
    row = await _saved_build_or_404(db, user, build_id)
    await delete_saved_build(db, row)
