"""Deterministic PC builder endpoints and saved builds."""

import logging
from datetime import UTC, datetime

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_user
from app.core.db import get_db
from app.models.builder import SavedBuild
from app.models.builder import SavedRecommendation as SavedRecommendationRow
from app.models.user import User
from app.schemas.builder import (
    BuildOptimizeRequest,
    BuildOptimizeResponse,
    BuildReport,
    BuildValidateRequest,
    SavedBuildCreate,
    SavedBuildRead,
    SavedBuildUpdate,
    SavedRecommendationCreate,
    SavedRecommendationRead,
    SavedRecommendationUpdate,
)
from app.services.builder import (
    BuilderSelectionError,
    compatible_build_budget_guidance,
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
    require_finished_build,
    to_read,
    update_saved_build,
)
from app.services.recommendation_explanations import explain_recommendations

router = APIRouter(prefix="/builder", tags=["builder"])
logger = logging.getLogger(__name__)


def _compatible_builds(reports: list[BuildReport]) -> list[BuildReport]:
    return [report for report in reports if report.compatible]


def _recommendation_read(row: SavedRecommendationRow) -> SavedRecommendationRead:
    return SavedRecommendationRead.model_validate(
        {
            "id": str(row.id),
            "name": row.name,
            "kind": row.kind,
            "payload": row.payload,
            "created_at": row.created_at,
            "updated_at": row.updated_at,
        }
    )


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
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> BuildOptimizeResponse:
    results = await optimize_builds(
        db,
        budget_egp=data.budget_egp,
        use_case=data.use_case,
        max_results=data.max_results,
        priority=data.priority,
        ram_gb=data.ram_gb,
        storage_gb=data.storage_gb,
        gpu_preference=data.gpu_preference,
        local_warranty=data.local_warranty,
        pickup_or_shipping=data.pickup_or_shipping,
    )
    lower_budget, upper_budget, minimum_budget = await compatible_build_budget_guidance(
        db,
        use_case=data.use_case,
        budget_egp=data.budget_egp,
        priority=data.priority,
        ram_gb=data.ram_gb,
        storage_gb=data.storage_gb,
        gpu_preference=data.gpu_preference,
        local_warranty=data.local_warranty,
        pickup_or_shipping=data.pickup_or_shipping,
    )
    reports = [report_from_result(result) for result in results]
    builds = _compatible_builds(reports)
    if len(builds) != len(reports):
        logger.error(
            "Optimizer produced %d incompatible build(s); excluding them from response",
            len(reports) - len(builds),
        )

    explanation_entries = []
    for index, report in enumerate(builds):
        claims: dict[str, object] = {
            "budget_fit" if (report.total_egp or 0) <= data.budget_egp else "over_budget": (
                report.total_egp or 0,
                data.budget_egp,
            ),
            "compatible" if report.compatible else "incompatible": True,
            "complete" if report.complete else "incomplete": True,
        }
        for component in report.components:
            claims[f"part:{component.category.value}"] = (
                component.category.value,
                component.name,
            )
        explanation_entries.append(
            {
                "id": f"build:{index}",
                "claims": claims,
                "sources": {
                    f"product:{component.product_id}": component.offer_url
                    for component in report.components
                    if component.offer_url
                },
            }
        )
    explanations = await explain_recommendations(
        explanation_entries,
        language=request.headers.get("accept-language", "en"),
    )
    for index, report in enumerate(builds):
        explanation = explanations.get(f"build:{index}", {})
        builds[index] = BuildReport.model_validate(
            {**report.model_dump(), **explanation}
        )

    return BuildOptimizeResponse(
        budget_egp=data.budget_egp,
        use_case=data.use_case,
        lower_budget_egp=lower_budget,
        upper_budget_egp=upper_budget,
        minimum_budget_egp=minimum_budget,
        builds=builds,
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


@router.post(
    "/recommendations",
    response_model=SavedRecommendationRead,
    status_code=status.HTTP_201_CREATED,
    summary="Save a desktop or laptop recommendation snapshot",
)
async def save_recommendation(
    data: SavedRecommendationCreate,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> SavedRecommendationRead:
    if data.kind == "laptop":
        laptop_id = data.payload.get("laptop_id") or data.payload.get("slug")
        if laptop_id is not None:
            await db.scalar(
                select(User.id).where(User.id == user.id).with_for_update()
            )
            existing_rows = await db.scalars(
                select(SavedRecommendationRow)
                .where(
                    SavedRecommendationRow.user_id == user.id,
                    SavedRecommendationRow.kind == "laptop",
                )
                .order_by(
                    SavedRecommendationRow.created_at.asc(),
                    SavedRecommendationRow.id.asc(),
                )
            )
            for existing in existing_rows:
                existing_id = existing.payload.get("laptop_id") or existing.payload.get(
                    "slug"
                )
                if existing_id is not None and str(existing_id) == str(laptop_id):
                    return _recommendation_read(existing)

    if data.kind == "desktop":
        try:
            result = await validate_selection(db, data.payload["product_ids"])
            require_finished_build(report_from_result(result))
        except (BuilderSelectionError, BuildNotSavableError) as exc:
            raise _selection_error(exc) from exc

    row = SavedRecommendationRow(
        user_id=user.id,
        name=data.name,
        kind=data.kind,
        payload=data.payload,
    )
    db.add(row)
    await db.flush()
    await db.refresh(row)
    return _recommendation_read(row)


@router.get(
    "/recommendations",
    response_model=list[SavedRecommendationRead],
    summary="List saved recommendations for the current user",
)
async def list_recommendations(
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> list[SavedRecommendationRead]:
    rows = (
        await db.scalars(
            select(SavedRecommendationRow)
            .where(SavedRecommendationRow.user_id == user.id)
            .order_by(
                SavedRecommendationRow.created_at.desc(),
                SavedRecommendationRow.id.desc(),
            )
            .limit(100)
        )
    ).all()
    items = [_recommendation_read(row) for row in rows]

    legacy_builds = await list_saved_builds(db, user, limit=100)
    for row in legacy_builds:
        report = await current_report(db, row)
        items.append(
            SavedRecommendationRead(
                id=f"build-{row.id}",
                name=row.name,
                kind="desktop",
                payload={
                    "product_ids": list(row.product_ids or []),
                    **report.model_dump(mode="json"),
                },
                created_at=row.created_at,
                updated_at=row.updated_at,
            )
        )

    def sort_key(item: SavedRecommendationRead) -> datetime:
        created_at = item.created_at
        if created_at.tzinfo is None:
            created_at = created_at.replace(tzinfo=UTC)
        return created_at

    return sorted(items, key=sort_key, reverse=True)[:100]


@router.patch(
    "/recommendations/{recommendation_id}",
    response_model=SavedRecommendationRead,
    summary="Rename or replace a saved recommendation",
)
async def update_recommendation(
    recommendation_id: str,
    data: SavedRecommendationUpdate,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> SavedRecommendationRead:
    if recommendation_id.startswith("build-"):
        try:
            build_id = int(recommendation_id.removeprefix("build-"))
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Saved recommendation not found",
            ) from exc
        row = await _saved_build_or_404(db, user, build_id)
        product_ids = list(row.product_ids or [])
        if data.payload is not None:
            candidate = SavedRecommendationCreate(
                name=data.name or row.name,
                kind="desktop",
                payload=data.payload,
            )
            product_ids = candidate.payload["product_ids"]
        try:
            row = await update_saved_build(
                db,
                row,
                SavedBuildUpdate(name=data.name, product_ids=product_ids),
            )
        except (BuilderSelectionError, BuildNotSavableError) as exc:
            raise _selection_error(exc) from exc
        report = await current_report(db, row)
        return SavedRecommendationRead(
            id=f"build-{row.id}",
            name=row.name,
            kind="desktop",
            payload={
                "product_ids": list(row.product_ids or []),
                **report.model_dump(mode="json"),
            },
            created_at=row.created_at,
            updated_at=row.updated_at,
        )

    try:
        saved_id = int(recommendation_id)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Saved recommendation not found",
        ) from exc
    row = await db.scalar(
        select(SavedRecommendationRow).where(
            SavedRecommendationRow.id == saved_id,
            SavedRecommendationRow.user_id == user.id,
        )
    )
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Saved recommendation not found",
        )

    if data.name is not None:
        row.name = data.name
    if data.payload is not None:
        candidate = SavedRecommendationCreate(
            name=row.name,
            kind=row.kind,
            payload=data.payload,
        )
        payload = candidate.payload
        if row.kind == "desktop":
            try:
                result = await validate_selection(db, payload["product_ids"])
                report = report_from_result(result)
                require_finished_build(report)
            except (BuilderSelectionError, BuildNotSavableError) as exc:
                raise _selection_error(exc) from exc
            payload = {
                **payload,
                **report.model_dump(mode="json"),
                "product_ids": payload["product_ids"],
            }
        row.payload = payload

    await db.flush()
    await db.refresh(row)
    return _recommendation_read(row)


@router.delete(
    "/recommendations/{recommendation_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete one of the current user's saved recommendations",
)
async def remove_recommendation(
    recommendation_id: str,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
) -> None:
    if recommendation_id.startswith("build-"):
        try:
            build_id = int(recommendation_id.removeprefix("build-"))
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Saved recommendation not found",
            ) from exc
        row = await _saved_build_or_404(db, user, build_id)
        await delete_saved_build(db, row)
        return

    try:
        saved_id = int(recommendation_id)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Saved recommendation not found",
        ) from exc
    row = await db.scalar(
        select(SavedRecommendationRow).where(
            SavedRecommendationRow.id == saved_id,
            SavedRecommendationRow.user_id == user.id,
        )
    )
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Saved recommendation not found",
        )
    await db.delete(row)
