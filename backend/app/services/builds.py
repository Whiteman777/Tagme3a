"""Saved-build persistence and schema conversion."""

from __future__ import annotations

from collections.abc import Sequence

from pydantic import ValidationError
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.builder import SavedBuild
from app.models.user import User
from app.schemas.builder import (
    BuildComponentRead,
    BuildIssueRead,
    BuildReport,
    SavedBuildCreate,
    SavedBuildUpdate,
)
from app.services.builder import (
    BuilderSelectionError,
    BuildResult,
    validate_selection,
)


class BuildNotSavableError(ValueError):
    """A selection is valid but cannot be stored as a finished build."""

    def __init__(self, message: str, report: BuildReport) -> None:
        super().__init__(message)
        self.report = report


def report_from_result(result: BuildResult) -> BuildReport:
    return BuildReport(
        compatible=result.compatible,
        complete=result.compatibility.complete,
        total_egp=result.total_egp,
        estimated_load_w=result.compatibility.estimated_load_w,
        recommended_psu_w=result.compatibility.recommended_psu_w,
        score=result.score or None,
        components=[
            BuildComponentRead(
                product_id=item.product.id,
                category=item.product.category,
                brand=item.product.brand,
                model=item.product.model,
                name=item.product.name,
                price_egp=item.price_egp,
                merchant_key=item.merchant_key,
                offer_url=item.offer_url,
            )
            for item in result.components
        ],
        issues=[
            BuildIssueRead(
                severity=issue.severity,
                code=issue.code,
                message=issue.message,
                components=list(issue.components),
            )
            for issue in result.compatibility.issues
        ],
    )


def _snapshot_report(row: SavedBuild) -> BuildReport:
    """Fall back to the report captured when the build was saved."""
    try:
        return BuildReport.model_validate(row.compatibility)
    except ValidationError:
        return BuildReport(
            compatible=False,
            complete=False,
            total_egp=row.total_egp,
            issues=[
                BuildIssueRead(
                    severity="warning",
                    code="SAVED_SNAPSHOT_UNAVAILABLE",
                    message=(
                        "The saved build snapshot cannot be read and one or more products "
                        "are no longer available."
                    ),
                )
            ],
        )


async def current_report(db: AsyncSession, row: SavedBuild) -> BuildReport:
    """Re-price a saved build against the live catalog."""
    try:
        result = await validate_selection(db, row.product_ids)
    except BuilderSelectionError:
        return _snapshot_report(row)
    return report_from_result(result)


def to_read(row: SavedBuild, report: BuildReport) -> dict:
    return {
        "id": row.id,
        "name": row.name,
        "product_ids": list(row.product_ids or []),
        "created_at": row.created_at,
        "updated_at": row.updated_at,
        "report": report,
    }


def require_finished_build(report: BuildReport) -> None:
    if not report.complete:
        missing = [
            issue.message
            for issue in report.issues
            if issue.severity == "error" or issue.code == "MISSING_COMPONENT"
        ]
        raise BuildNotSavableError(
            "Only a complete build can be saved. " + " ".join(missing),
            report,
        )
    if not report.compatible:
        blocking = [
            issue.message for issue in report.issues if issue.severity == "error"
        ]
        raise BuildNotSavableError(
            "This build has compatibility conflicts. " + " ".join(blocking),
            report,
        )


async def create_saved_build(
    db: AsyncSession, user: User, data: SavedBuildCreate
) -> SavedBuild:
    result = await validate_selection(db, data.product_ids)
    report = report_from_result(result)
    require_finished_build(report)

    row = SavedBuild(
        user_id=user.id,
        name=data.name.strip(),
        product_ids=list(dict.fromkeys(data.product_ids)),
        total_egp=report.total_egp,
        compatibility=report.model_dump(mode="json"),
    )
    db.add(row)
    await db.flush()
    await db.refresh(row)
    return row


async def list_saved_builds(
    db: AsyncSession, user: User, *, limit: int = 100
) -> Sequence[SavedBuild]:
    stmt = (
        select(SavedBuild)
        .where(SavedBuild.user_id == user.id)
        .order_by(SavedBuild.created_at.desc(), SavedBuild.id.desc())
        .limit(limit)
    )
    return (await db.scalars(stmt)).all()


async def get_saved_build(
    db: AsyncSession, user: User, build_id: int
) -> SavedBuild | None:
    stmt = select(SavedBuild).where(
        SavedBuild.id == build_id, SavedBuild.user_id == user.id
    )
    return await db.scalar(stmt)


async def update_saved_build(
    db: AsyncSession, row: SavedBuild, data: SavedBuildUpdate
) -> SavedBuild:
    fields = data.model_dump(exclude_unset=True)
    if "name" in fields and fields["name"] is not None:
        row.name = fields["name"].strip()
    if "product_ids" in fields and fields["product_ids"] is not None:
        result = await validate_selection(db, fields["product_ids"])
        report = report_from_result(result)
        require_finished_build(report)
        row.product_ids = list(dict.fromkeys(fields["product_ids"]))
        row.total_egp = report.total_egp
        row.compatibility = report.model_dump(mode="json")
    await db.flush()
    await db.refresh(row)
    return row


async def delete_saved_build(db: AsyncSession, row: SavedBuild) -> None:
    await db.delete(row)
    await db.flush()
