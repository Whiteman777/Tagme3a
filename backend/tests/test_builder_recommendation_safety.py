from app.api.v1.builder import _compatible_builds
from app.schemas.builder import BuildReport


def test_optimizer_response_excludes_incompatible_builds() -> None:
    compatible = BuildReport.model_construct(compatible=True)
    incompatible = BuildReport.model_construct(compatible=False)

    assert _compatible_builds([compatible, incompatible]) == [compatible]
