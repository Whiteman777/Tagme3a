from __future__ import annotations

import json

import pytest

from app.services import recommendation_explanations as explanations


@pytest.fixture(autouse=True)
def clear_explanation_cache() -> None:
    explanations._cache.clear()


@pytest.mark.asyncio
async def test_explanation_falls_back_in_arabic_and_only_returns_safe_sources(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(explanations.settings, "GEMINI_API_KEY", "")
    result = await explanations.explain_recommendations(
        [
            {
                "id": "laptop:17",
                "claims": {
                    "fit": "gaming",
                    "budget_fit": (42000, 50000),
                    "spec:gpu": ("gpu", "RTX 4050"),
                },
                "sources": {
                    "product:17": "https://shop.example/laptop",
                    "bad-link": "javascript:alert(1)",
                },
            }
        ],
        language="ar-EG",
    )

    item = result["laptop:17"]
    assert item["explanation_source"] == "deterministic"
    assert "الألعاب" in item["explanation"]
    assert "42,000 ج.م" in item["explanation"]
    assert item["sources"] == [
        {
            "id": "product:17",
            "label": "17",
            "url": "https://shop.example/laptop",
        }
    ]


def test_provider_output_must_use_only_supplied_fact_and_source_ids() -> None:
    entries = [
        {
            "id": "build:0",
            "claims": {"compatible": True, "budget_fit": (20000, 25000)},
            "sources": {"product:1": "https://shop.example/cpu"},
        }
    ]
    valid = {
        "steps": [
            {
                "type": "model_output",
                "content": [
                    {
                        "type": "text",
                        "text": json.dumps(
                            {
                                "recommendations": [
                                    {
                                        "id": "build:0",
                                        "reason_ids": ["compatible"],
                                        "source_ids": ["product:1"],
                                    }
                                ]
                            }
                        ),
                    }
                ],
            }
        ]
    }
    assert explanations._parse_provider_selection(valid, entries) == {
        "build:0": ["compatible", "source:product:1"]
    }
    invalid = {
        "steps": [
            {
                "type": "model_output",
                "content": [
                    {
                        "type": "text",
                        "text": json.dumps(
                            {
                                "recommendations": [
                                    {
                                        "id": "build:0",
                                        "reason_ids": ["invented_fact"],
                                        "source_ids": ["https://invented.example"],
                                    }
                                ]
                            }
                        ),
                    }
                ],
            }
        ]
    }
    assert explanations._parse_provider_selection(invalid, entries) is None


@pytest.mark.asyncio
async def test_request_selection_uses_stateless_gemini_interactions(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    request: dict = {}
    entries = [
        {
            "id": "build:0",
            "claims": {"compatible": True},
            "sources": {"product:1": "https://shop.example/cpu"},
        }
    ]

    class Response:
        def raise_for_status(self) -> None:
            pass

        def json(self) -> dict:
            return {
                "steps": [
                    {
                        "type": "model_output",
                        "content": [
                            {
                                "type": "text",
                                "text": json.dumps(
                                    {
                                        "recommendations": [
                                            {
                                                "id": "build:0",
                                                "reason_ids": ["compatible"],
                                                "source_ids": ["product:1"],
                                            }
                                        ]
                                    }
                                ),
                            }
                        ],
                    }
                ]
            }

    class Client:
        def __init__(self, **_: object) -> None:
            pass

        async def __aenter__(self) -> Client:
            return self

        async def __aexit__(self, *_: object) -> None:
            pass

        async def post(self, url: str, **kwargs: object) -> Response:
            request["url"] = url
            request.update(kwargs)
            return Response()

    monkeypatch.setattr(explanations.settings, "GEMINI_API_KEY", "test-key")
    monkeypatch.setattr(explanations.httpx, "AsyncClient", Client)

    result = await explanations._request_selection(entries, "en")

    assert result == {"build:0": ["compatible", "source:product:1"]}
    assert request["url"] == ("https://generativelanguage.googleapis.com/v1beta/interactions")
    assert request["headers"] == {"x-goog-api-key": "test-key"}
    assert request["json"]["model"] == "gemini-4-hydrogen"
    assert request["json"]["store"] is False
    assert request["json"]["response_format"]["mime_type"] == "application/json"


@pytest.mark.asyncio
async def test_successful_ai_selections_are_cached_and_rendered_from_server_facts(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    calls = 0

    async def select(entries: list[dict], language: str) -> dict[str, list[str]]:
        nonlocal calls
        calls += 1
        return {"laptop:18": ["spec:gpu", "source:product:18"]}

    monkeypatch.setattr(explanations, "_request_selection", select)
    entries = [
        {
            "id": "laptop:18",
            "claims": {"fit": "gaming", "spec:gpu": ("gpu", "RTX 4060")},
            "sources": {"product:18": "https://shop.example/gpu"},
        }
    ]

    first = await explanations.explain_recommendations(entries, language="en")
    second = await explanations.explain_recommendations(entries, language="en")

    assert first == second
    assert calls == 1
    assert first["laptop:18"]["explanation_source"] == "ai"
    assert first["laptop:18"]["explanation"] == "Gpu specification: RTX 4060."


@pytest.mark.asyncio
async def test_score_reason_explains_rank_drivers_and_user_preferences(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    async def select(entries: list[dict], language: str) -> dict[str, list[str]]:
        return {"laptop:19": ["fit", "budget_fit"]}

    monkeypatch.setattr(explanations, "_request_selection", select)
    result = await explanations.explain_recommendations(
        [
            {
                "id": "laptop:19",
                "claims": {
                    "score_reason": {
                        "is_top_choice": True,
                        "use_case": "gaming",
                        "priority": "balanced",
                        "score": 55.77,
                        "coverage": 0.94,
                        "factors": [
                            {
                                "key": "gpu",
                                "raw": "RTX 3050",
                                "points": 19.6,
                            },
                            {
                                "key": "cpu",
                                "raw": "Ryzen 7 7445HS",
                                "points": 17.2,
                            },
                        ],
                        "preferences": {
                            "ram_gb": 8,
                            "gpu_preference": "nvidia",
                        },
                    },
                    "fit": "gaming",
                    "budget_fit": (51599, 100000),
                },
                "sources": {},
            }
        ],
        language="en",
    )

    explanation = result["laptop:19"]["explanation"]
    assert "top-ranked result for your gaming request" in explanation
    assert explanation.count("top-ranked result for your gaming request") == 1
    assert "RTX 3050 (19.6 points)" in explanation
    assert "Ryzen 7 7445HS (17.2 points)" in explanation
    assert "RAM: 8 GB" in explanation
    assert "NVIDIA graphics" in explanation
    assert "EGP 51,599" in explanation

    arabic = await explanations.explain_recommendations(
        [
            {
                "id": "laptop:19",
                "claims": {
                    "score_reason": {
                        "is_top_choice": True,
                        "use_case": "gaming",
                        "priority": "balanced",
                        "score": 55.77,
                        "coverage": 0.94,
                        "factors": [
                            {
                                "key": "gpu",
                                "raw": "RTX 3050",
                                "points": 19.6,
                            }
                        ],
                        "preferences": {"ram_gb": 8},
                    },
                    "fit": "gaming",
                    "budget_fit": (51599, 100000),
                },
                "sources": {},
            }
        ],
        language="ar-EG",
    )
    arabic_explanation = arabic["laptop:19"]["explanation"]
    assert "الخيار الأعلى ترتيبًا" in arabic_explanation
    assert "الرسوميات: RTX 3050" in arabic_explanation
    assert "الذاكرة: 8 جيجابايت" in arabic_explanation
