"""Grounded bilingual recommendation explanations via optional Gemini.

The model may select only server-authored claim and source IDs. All user-visible
copy and links are rendered from those trusted inputs, so model output cannot
change selection, scores, prices, compatibility, or introduce URLs.
"""

from __future__ import annotations

import asyncio
import hashlib
import json
import time
from collections import OrderedDict
from typing import Any
from urllib.parse import urlsplit

import httpx

from app.core.config import settings

_CACHE_TTL_SECONDS = 3600
_CACHE_MAX_ITEMS = 512
_MAX_PROVIDER_TIMEOUT_SECONDS = 10.0
_cache: OrderedDict[str, tuple[float, dict[str, list[str]]]] = OrderedDict()


def _source_is_safe(url: str) -> bool:
    try:
        parsed = urlsplit(url)
        return parsed.scheme in {"http", "https"} and bool(parsed.netloc)
    except ValueError:
        return False


def _cache_key(entries: list[dict[str, Any]], language: str) -> str:
    encoded = json.dumps(
        {"language": language, "entries": entries},
        sort_keys=True,
        ensure_ascii=False,
        separators=(",", ":"),
        default=str,
    ).encode()
    return hashlib.sha256(encoded).hexdigest()


def _cached_selection(key: str) -> dict[str, list[str]] | None:
    cached = _cache.get(key)
    if cached is None:
        return None
    expires, selections = cached
    if expires <= time.monotonic():
        del _cache[key]
        return None
    _cache.move_to_end(key)
    return selections


def _cache_selection(key: str, selections: dict[str, list[str]]) -> None:
    _cache[key] = (time.monotonic() + _CACHE_TTL_SECONDS, selections)
    _cache.move_to_end(key)
    while len(_cache) > _CACHE_MAX_ITEMS:
        _cache.popitem(last=False)


def _fallback_selections(entries: list[dict[str, Any]]) -> dict[str, list[str]]:
    return {
        entry["id"]: [
            *list(entry["claims"])[:3],
            *(f"source:{source_id}" for source_id in list(entry["sources"])[:8]),
        ]
        for entry in entries
    }


def _parse_provider_selection(
    payload: Any, entries: list[dict[str, Any]]
) -> dict[str, list[str]] | None:
    if not isinstance(payload, dict) or not isinstance(payload.get("steps"), list):
        return None
    output_text = "".join(
        part["text"]
        for step in payload["steps"]
        if isinstance(step, dict)
        and step.get("type") == "model_output"
        and isinstance(step.get("content"), list)
        for part in step["content"]
        if isinstance(part, dict)
        and part.get("type") == "text"
        and isinstance(part.get("text"), str)
    )
    if not output_text:
        return None
    try:
        rows = json.loads(output_text)["recommendations"]
    except (KeyError, TypeError, json.JSONDecodeError):
        return None
    if not isinstance(rows, list) or len(rows) != len(entries):
        return None

    allowed = {entry["id"]: (set(entry["claims"]), set(entry["sources"])) for entry in entries}
    selections: dict[str, list[str]] = {}
    for row in rows:
        if not isinstance(row, dict) or set(row) != {
            "id",
            "reason_ids",
            "source_ids",
        }:
            return None
        item_id = row["id"]
        if not isinstance(item_id, str) or item_id not in allowed or item_id in selections:
            return None
        reason_ids, source_ids = row["reason_ids"], row["source_ids"]
        if (
            not isinstance(reason_ids, list)
            or not reason_ids
            or len(reason_ids) > 3
            or any(not isinstance(value, str) for value in reason_ids)
            or len(set(reason_ids)) != len(reason_ids)
            or not set(reason_ids).issubset(allowed[item_id][0])
            or not isinstance(source_ids, list)
            or len(source_ids) > 8
            or any(not isinstance(value, str) for value in source_ids)
            or len(set(source_ids)) != len(source_ids)
            or not set(source_ids).issubset(allowed[item_id][1])
        ):
            return None
        selections[item_id] = reason_ids + [f"source:{value}" for value in source_ids]
    return selections if len(selections) == len(entries) else None


async def _request_selection(
    entries: list[dict[str, Any]], language: str
) -> dict[str, list[str]] | None:
    if not settings.GEMINI_API_KEY:
        return None

    url = "https://generativelanguage.googleapis.com/v1beta/interactions"
    prompt = {
        "language": language,
        "recommendations": [
            {
                "id": entry["id"],
                "claims": entry["claims"],
                "source_ids": entry["sources"],
            }
            for entry in entries
        ],
    }
    instructions = (
        "Select up to three useful claim IDs for each recommendation and only "
        "source IDs that are directly relevant. Do not write prose, facts, or URLs. "
        "Use only supplied IDs. Input data:\n"
    )
    response_schema = {
        "type": "object",
        "properties": {
            "recommendations": {
                "type": "array",
                "items": {
                    "type": "object",
                    "properties": {
                        "id": {"type": "string"},
                        "reason_ids": {
                            "type": "array",
                            "items": {"type": "string"},
                        },
                        "source_ids": {
                            "type": "array",
                            "items": {"type": "string"},
                        },
                    },
                    "required": ["id", "reason_ids", "source_ids"],
                },
            }
        },
        "required": ["recommendations"],
    }
    body = {
        "model": settings.GEMINI_MODEL,
        "input": instructions + json.dumps(prompt, ensure_ascii=False, default=str),
        "store": False,
        "response_format": {
            "type": "text",
            "mime_type": "application/json",
            "schema": response_schema,
        },
    }
    timeout = min(
        max(settings.RECOMMENDATION_AI_TIMEOUT_SECONDS, 0.1),
        _MAX_PROVIDER_TIMEOUT_SECONDS,
    )
    try:
        async with asyncio.timeout(timeout):
            async with httpx.AsyncClient(timeout=timeout) as client:
                response = await client.post(
                    url,
                    headers={"x-goog-api-key": settings.GEMINI_API_KEY},
                    json=body,
                )
        response.raise_for_status()
        return _parse_provider_selection(response.json(), entries)
    except (TimeoutError, httpx.HTTPError, ValueError, TypeError):
        return None


def _render_claim(claim_id: str, value: Any, language: str) -> str:
    if claim_id == "budget_fit":
        price, budget = value
        if language == "ar":
            return f"السعر {price:,.0f} ج.م، ضمن ميزانيتك البالغة {budget:,.0f} ج.م."
        return f"At EGP {price:,.0f}, it fits your EGP {budget:,.0f} budget."
    if claim_id == "over_budget":
        price, budget = value
        if language == "ar":
            return f"السعر {price:,.0f} ج.م، أعلى من الميزانية المحددة {budget:,.0f} ج.م."
        return f"At EGP {price:,.0f}, it is above your EGP {budget:,.0f} budget."
    if claim_id == "compatible":
        return (
            "التجميعة متوافقة حسب فحص القطع الحالي."
            if language == "ar"
            else "The selected components pass the current compatibility checks."
        )
    if claim_id == "incompatible":
        return (
            "قد تتعارض بعض القطع حسب فحص التوافق الحالي."
            if language == "ar"
            else "The current compatibility check found component conflicts."
        )
    if claim_id == "complete":
        return (
            "تتضمن التجميعة المكونات المطلوبة."
            if language == "ar"
            else "The build includes the required components."
        )
    if claim_id == "incomplete":
        return (
            "بعض مكونات التجميعة غير متوفرة."
            if language == "ar"
            else "Some required components are missing."
        )
    if claim_id.startswith("part:"):
        slot, name = value
        if language == "ar":
            return f"يتضمن الاختيار {slot}: {name}."
        return f"The build includes {name} for {slot}."
    if claim_id.startswith("spec:"):
        label, raw = value
        labels_ar = {
            "cpu": "المعالج",
            "gpu": "الرسوميات",
            "ram": "الذاكرة",
            "storage": "التخزين",
            "display": "الشاشة",
            "portability": "سهولة الحمل",
            "battery": "البطارية",
        }
        if language == "ar":
            return f"مواصفة {labels_ar.get(label, label)}: {raw}."
        return f"{label.title()} specification: {raw}."
    if claim_id == "score_reason":
        if not isinstance(value, dict):
            return ""
        use_cases = {
            "gaming": ("gaming", "الألعاب"),
            "engineering": ("engineering", "الهندسة"),
            "editing": ("video editing", "تحرير الفيديو"),
            "3d": ("3D work", "التصميم ثلاثي الأبعاد"),
            "student": ("study", "الدراسة"),
        }
        priorities = {
            "maximum_performance": ("maximum-performance", "أقصى أداء"),
            "best_value": ("best-value", "أفضل قيمة"),
            "portability": ("portability", "سهولة الحمل"),
            "battery_life": ("battery-life", "عمر البطارية"),
            "balanced": ("balanced", "متوازن"),
        }
        use_case, use_case_ar = use_cases.get(
            str(value.get("use_case")), ("your use case", "استخدامك")
        )
        priority, priority_ar = priorities.get(str(value.get("priority")), ("balanced", "متوازن"))
        score = value.get("score")
        score_text = f"{score:.1f}" if isinstance(score, (int, float)) else "—"
        top = value.get("is_top_choice") is True
        factors = value.get("factors")
        factor_labels = {
            "gpu": ("Graphics", "الرسوميات"),
            "cpu": ("Processor", "المعالج"),
            "ram": ("Memory", "الذاكرة"),
            "storage": ("Storage", "التخزين"),
            "display": ("Display", "الشاشة"),
            "portability": ("Portability", "سهولة الحمل"),
            "battery": ("Battery", "البطارية"),
        }
        rendered_factors = []
        if isinstance(factors, list):
            for factor in factors:
                if not isinstance(factor, dict) or not isinstance(factor.get("raw"), str):
                    continue
                key = str(factor.get("key", ""))
                label, label_ar = factor_labels.get(key, (key.title(), key))
                points = factor.get("points")
                if not isinstance(points, (int, float)):
                    continue
                rendered_factors.append(
                    f"{label}: {factor['raw']} ({points:.1f} points)"
                    if language != "ar"
                    else f"{label_ar}: {factor['raw']} ({points:.1f} نقطة)"
                )
        coverage = value.get("coverage")
        coverage_text = f"{coverage:.0%}" if isinstance(coverage, (int, float)) else None
        if language == "ar":
            opening = (
                f"هذا هو الخيار الأعلى ترتيبًا لاحتياجك إلى {use_case_ar} "
                f"وفق أولوية {priority_ar} (درجة {score_text}/100)."
                if top
                else f"حصل هذا الخيار على {score_text}/100 لاحتياجك إلى "
                f"{use_case_ar} وفق أولوية {priority_ar}."
            )
            parts = [opening]
            if rendered_factors:
                parts.append("أكثر المواصفات تأثيرًا: " + "، ".join(rendered_factors) + ".")
            if coverage_text:
                parts.append(f"اعتمد التقييم على {coverage_text} من مؤشرات التقييم الموزونة.")
        else:
            opening = (
                f"This is the top-ranked result for your {use_case} request "
                f"with {priority} priority (score {score_text}/100)."
                if top
                else f"It scored {score_text}/100 for your {use_case} request "
                f"with {priority} priority."
            )
            parts = [opening]
            if rendered_factors:
                parts.append(
                    "Its strongest recorded score drivers are " + ", ".join(rendered_factors) + "."
                )
            if coverage_text:
                parts.append(
                    f"The score uses recorded values for {coverage_text} "
                    "of the weighted scoring dimensions."
                )
        preferences = value.get("preferences")
        if isinstance(preferences, dict) and preferences:
            labels_en = {
                "ram_gb": "RAM",
                "storage_gb": "storage",
                "gpu_preference": "graphics preference",
                "screen_size": "screen size",
                "brand": "brand",
                "local_warranty": "local-warranty requirement",
                "pickup_or_shipping": "pickup or shipping requirement",
            }
            labels_ar = {
                "ram_gb": "الذاكرة",
                "storage_gb": "التخزين",
                "gpu_preference": "الرسوميات",
                "screen_size": "حجم الشاشة",
                "brand": "العلامة التجارية",
                "local_warranty": "الضمان المحلي",
                "pickup_or_shipping": "الاستلام أو الشحن",
            }
            preference_labels = labels_ar if language == "ar" else labels_en
            gpu_preferences = {
                "integrated": ("integrated graphics", "رسوميات مدمجة"),
                "nvidia": ("NVIDIA graphics", "رسوميات NVIDIA"),
                "amd": ("AMD graphics", "رسوميات AMD"),
            }
            preference_text = []
            for key, item in preferences.items():
                label = preference_labels.get(key, key)
                if key in {"local_warranty", "pickup_or_shipping"} and item is True:
                    preference_text.append(label)
                    continue
                if key == "gpu_preference":
                    value_en, value_ar = gpu_preferences.get(str(item), (str(item), str(item)))
                    item_text = value_ar if language == "ar" else value_en
                elif key == "ram_gb":
                    item_text = f"{item} GB" if language != "ar" else f"{item} جيجابايت"
                elif key == "storage_gb":
                    storage = float(item)
                    if storage >= 1024 and storage % 1024 == 0:
                        item_text = (
                            f"{storage / 1024:g} TB"
                            if language != "ar"
                            else f"{storage / 1024:g} تيرابايت"
                        )
                    else:
                        item_text = f"{item} GB" if language != "ar" else f"{item} جيجابايت"
                elif key == "screen_size":
                    item_text = f"{item} inch" if language != "ar" else f"{item} بوصة"
                else:
                    item_text = str(item)
                preference_text.append(f"{label}: {item_text}")
            parts.append(
                (
                    "ويلبي أيضًا تفضيلاتك المحددة: "
                    if language == "ar"
                    else "It also matches your selected preferences: "
                )
                + ("، " if language == "ar" else ", ").join(preference_text)
                + "."
            )
        return " ".join(parts)
    if claim_id == "fit":
        use_case = value
        uses_ar = {
            "gaming": "الألعاب",
            "engineering": "الهندسة",
            "editing": "تحرير الفيديو",
            "3d": "التصميم ثلاثي الأبعاد",
            "student": "الدراسة",
        }
        return (
            f"رُتّب هذا الخيار ليتناسب مع {uses_ar.get(use_case, use_case)}."
            if language == "ar"
            else f"Ranked for your {use_case} use case."
        )
    return ""


async def explain_recommendations(
    entries: list[dict[str, Any]], *, language: str = "en"
) -> dict[str, dict[str, Any]]:
    """Return rendered explanations and trusted merchant sources by entry ID."""
    normalized_language = "ar" if language.casefold().startswith("ar") else "en"
    clean_entries: list[dict[str, Any]] = []
    for entry in entries:
        claims = {
            key: value
            for key, value in entry.get("claims", {}).items()
            if isinstance(key, str) and key
        }
        sources = {
            key: url
            for key, url in entry.get("sources", {}).items()
            if isinstance(key, str) and isinstance(url, str) and _source_is_safe(url)
        }
        clean_entries.append({"id": str(entry["id"]), "claims": claims, "sources": sources})
    if not clean_entries:
        return {}

    cache_key = _cache_key(clean_entries, normalized_language)
    selections = _cached_selection(cache_key)
    provider_used = selections is not None
    if selections is None:
        selections = await _request_selection(clean_entries, normalized_language)
        if selections is not None:
            _cache_selection(cache_key, selections)
            provider_used = True
        else:
            selections = _fallback_selections(clean_entries)

    results: dict[str, dict[str, Any]] = {}
    for entry in clean_entries:
        selected = selections.get(entry["id"], [])
        reason_ids = [value for value in selected if not value.startswith("source:")]
        if "score_reason" in entry["claims"]:
            reason_ids = [
                "score_reason",
                *(
                    reason_id
                    for reason_id in reason_ids
                    if reason_id not in {"fit", "score_reason"}
                ),
            ]
        source_ids = list(entry["sources"])
        if not reason_ids:
            reason_ids = list(entry["claims"])[:3]
        explanation = " ".join(
            text
            for key in reason_ids
            if (text := _render_claim(key, entry["claims"][key], normalized_language))
        )
        if not explanation:
            explanation = (
                "لا تتوفر تفاصيل كافية لشرح هذا الاختيار."
                if normalized_language == "ar"
                else "There is not enough verified detail to explain this choice."
            )
        results[entry["id"]] = {
            "explanation": explanation,
            "explanation_source": "ai" if provider_used else "deterministic",
            "sources": [
                {
                    "id": source_id,
                    "label": source_id.removeprefix("product:"),
                    "url": entry["sources"][source_id],
                }
                for source_id in source_ids
                if source_id in entry["sources"]
            ],
        }
    return results
