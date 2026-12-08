"""Standalone mock API tests — no DB, Firebase, Redis or Meilisearch involved."""

from collections.abc import AsyncGenerator
from decimal import Decimal

import pytest
from httpx import ASGITransport, AsyncClient

from app.mock_main import create_app

USER_TOKEN = "mock-user-token"
ADMIN_TOKEN = "mock-admin-token"


def auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
async def client() -> AsyncGenerator[AsyncClient, None]:
    transport = ASGITransport(app=create_app())
    async with AsyncClient(transport=transport, base_url="http://mock") as http_client:
        yield http_client


async def test_health_and_ready(client: AsyncClient) -> None:
    health = await client.get("/health")
    assert health.status_code == 200
    assert health.json()["status"] == "ok"
    assert health.json()["service"] == "tagme3a-mock-api"
    assert health.json()["mock"] is True

    ready = await client.get("/ready")
    assert ready.status_code == 200
    assert ready.json() == {"status": "ready", "mode": "in-memory"}


async def test_no_dependency_overrides_needed() -> None:
    """The mock app must be usable without the real app's DB/Firebase overrides."""
    app = create_app()
    assert app.dependency_overrides == {}
    assert app.state.mock.products


async def test_auth_requires_token_and_sync_updates_profile(client: AsyncClient) -> None:
    missing = await client.get("/api/v1/auth/me")
    assert missing.status_code == 401

    me = await client.get("/api/v1/auth/me", headers=auth(USER_TOKEN))
    assert me.status_code == 200
    assert me.json()["role"] == "user"

    synced = await client.post(
        "/api/v1/auth/sync",
        headers=auth(USER_TOKEN),
        json={"email": "tester@example.com", "display_name": "Test User"},
    )
    assert synced.status_code == 200, synced.text
    assert synced.json()["display_name"] == "Test User"
    assert synced.json()["email"] == "tester@example.com"

    me_again = await client.get("/api/v1/auth/me", headers=auth(USER_TOKEN))
    assert me_again.json()["display_name"] == "Test User"


async def test_list_search_and_filters(client: AsyncClient) -> None:
    page = await client.get("/api/v1/products")
    assert page.status_code == 200
    body = page.json()
    assert body["total"] == 18
    assert body["search_backend"] == "memory"
    assert body["items"][0]["lowest_price_egp"] is not None

    arabic = await client.get("/api/v1/products", params={"q": "جيجابايت"})
    assert arabic.status_code == 200
    assert arabic.json()["total"] >= 1

    filtered = await client.get("/api/v1/products", params={"category": "gpu", "merchant": "sigma"})
    assert filtered.status_code == 200
    assert filtered.json()["total"] == 3
    assert all(item["category"] == "gpu" for item in filtered.json()["items"])

    descending = await client.get("/api/v1/products", params={"sort": "price_desc"})
    prices = [Decimal(item["lowest_price_egp"]) for item in descending.json()["items"]]
    assert prices == sorted(prices, reverse=True)

    paged = await client.get("/api/v1/products", params={"page": 2, "page_size": 5})
    assert paged.json()["total"] == 18
    assert len(paged.json()["items"]) == 5
    assert paged.json()["page"] == 2


async def test_list_facets_spread_and_new_sorts(client: AsyncClient) -> None:
    am5 = await client.get("/api/v1/products", params={"socket": "AM5"})
    assert am5.status_code == 200
    am5_slugs = {item["slug"] for item in am5.json()["items"]}
    assert {"ryzen-5-7600", "b650m-k", "cooler-peerless-assassin-120-se"} <= am5_slugs

    ddr5 = await client.get("/api/v1/products", params={"ram_type": "ddr5"})
    assert ddr5.status_code == 200
    ddr5_slugs = {item["slug"] for item in ddr5.json()["items"]}
    assert {"ddr5-16g-6000", "intel-i5-14600kf"} <= ddr5_slugs
    assert "psu-750w-gold" not in ddr5_slugs

    vram = await client.get("/api/v1/products", params={"min_vram_gb": 12})
    assert vram.status_code == 200
    assert {item["slug"] for item in vram.json()["items"]} == {
        "rtx-4070-super",
        "rx-7800-xt",
    }

    # Every mock product keeps a sigma/compumarts/nekhely offer in stock.
    unavailable = await client.get("/api/v1/products", params={"in_stock": "false"})
    assert unavailable.json()["total"] == 0
    available = await client.get("/api/v1/products", params={"in_stock": "true"})
    assert available.json()["total"] == 18

    popular = await client.get(
        "/api/v1/products", params={"sort": "popularity", "page_size": 50}
    )
    assert popular.status_code == 200
    counts = [item["merchant_count"] for item in popular.json()["items"]]
    assert counts == sorted(counts, reverse=True)

    best = await client.get(
        "/api/v1/products", params={"sort": "best_offer", "page_size": 50}
    )
    assert best.status_code == 200
    assert len(best.json()["items"]) == 18

    item = popular.json()["items"][0]
    lowest = Decimal(str(item["lowest_price_egp"]))
    highest = Decimal(str(item["highest_price_egp"]))
    assert highest > lowest
    assert Decimal(str(item["price_spread_egp"])) == highest - lowest


async def test_detail_ranks_eligible_offers_and_includes_history(client: AsyncClient) -> None:
    response = await client.get("/api/v1/products/rtx-4060-windforce")
    assert response.status_code == 200
    body = response.json()

    assert body["best_offer"]["merchant"]["key"] == "sigma"
    assert body["best_offer"]["reason"] == "lowest_price_in_stock"
    assert body["best_offer"]["sponsored"] is False

    in_stock_prices = [Decimal(o["price_egp"]) for o in body["offers"] if o["in_stock"]]
    assert in_stock_prices == sorted(in_stock_prices)
    assert body["offers"][-1]["merchant"]["key"] == "compumarts"
    assert all(offer["merchant"]["key"] != "2b" for offer in body["offers"])
    assert body["merchant_count"] == 3
    assert len(body["price_history"]) == 9


async def test_merchants_and_price_history_endpoints(client: AsyncClient) -> None:
    merchants = await client.get("/api/v1/products/merchants")
    assert merchants.status_code == 200
    assert [m["key"] for m in merchants.json()] == ["sigma", "compumarts", "nekhely", "2b"]

    history = await client.get("/api/v1/products/1/price-history", params={"limit": 5})
    assert history.status_code == 200
    assert len(history.json()) == 5

    unknown = await client.get("/api/v1/products/9999/price-history")
    assert unknown.status_code == 200
    assert unknown.json() == []

    not_found = await client.get("/api/v1/products/does-not-exist")
    assert not_found.status_code == 404


async def test_admin_role_behavior(client: AsyncClient) -> None:
    payload = {
        "slug": "test-part",
        "category": "cpu",
        "brand": "Test",
        "model": "X1",
        "name": "Test Part",
    }

    forbidden = await client.post("/api/v1/admin/products", headers=auth(USER_TOKEN), json=payload)
    assert forbidden.status_code == 403

    created = await client.post("/api/v1/admin/products", headers=auth(ADMIN_TOKEN), json=payload)
    assert created.status_code == 201, created.text
    product_id = created.json()["id"]
    assert created.json()["best_offer"] is None

    duplicate = await client.post("/api/v1/admin/products", headers=auth(ADMIN_TOKEN), json=payload)
    assert duplicate.status_code == 409

    updated = await client.patch(
        f"/api/v1/admin/products/{product_id}",
        headers=auth(ADMIN_TOKEN),
        json={"name": "Updated Part"},
    )
    assert updated.status_code == 200, updated.text
    assert updated.json()["name"] == "Updated Part"

    deleted = await client.delete(f"/api/v1/admin/products/{product_id}", headers=auth(ADMIN_TOKEN))
    assert deleted.status_code == 204

    gone = await client.get("/api/v1/products/test-part")
    assert gone.status_code == 404


async def _component_ids(client: AsyncClient) -> dict[str, int]:
    page = await client.get("/api/v1/products", params={"page_size": 100})
    return {item["slug"]: item["id"] for item in page.json()["items"]}


def _full_build(ids: dict[str, int]) -> list[int]:
    return [
        ids["ryzen-5-7600"],
        ids["b650m-k"],
        ids["ddr5-16g-6000"],
        ids["rtx-4060-windforce"],
        ids["ssd-1tb-nvme"],
        ids["case-nzxt-h5"],
        ids["cooler-peerless-assassin-120-se"],
        ids["psu-750w-gold"],
    ]


async def test_builder_validate_and_optimize(client: AsyncClient) -> None:
    ids = await _component_ids(client)

    validated = await client.post(
        "/api/v1/builder/validate", json={"product_ids": _full_build(ids)}
    )
    assert validated.status_code == 200, validated.text
    body = validated.json()
    assert body["compatible"] is True
    assert body["complete"] is True
    assert Decimal(body["total_egp"]) > 0

    optimized = await client.post(
        "/api/v1/builder/optimize",
        json={"budget_egp": "60000", "use_case": "gaming", "max_results": 2},
    )
    assert optimized.status_code == 200, optimized.text
    builds = optimized.json()["builds"]
    assert len(builds) >= 1
    assert all(build["compatible"] for build in builds)
    assert all(Decimal(build["total_egp"]) <= Decimal("60000") for build in builds)

    incompatible = await client.post(
        "/api/v1/builder/validate",
        json={"product_ids": [ids["ryzen-5-7600"], ids["z790-a"]]},
    )
    assert incompatible.status_code == 200
    assert incompatible.json()["compatible"] is False

    rejected = await client.post("/api/v1/builder/validate", json={"product_ids": [9999]})
    assert rejected.status_code == 422


async def test_saved_builds_are_owner_scoped(client: AsyncClient) -> None:
    ids = await _component_ids(client)

    created = await client.post(
        "/api/v1/builder/builds",
        headers=auth(USER_TOKEN),
        json={"name": "Mock gaming build", "product_ids": _full_build(ids)},
    )
    assert created.status_code == 201, created.text
    build_id = created.json()["id"]

    listed = await client.get("/api/v1/builder/builds", headers=auth(USER_TOKEN))
    assert [item["id"] for item in listed.json()] == [build_id]

    hidden = await client.get(f"/api/v1/builder/builds/{build_id}", headers=auth("another-token"))
    assert hidden.status_code == 404
    hidden_list = await client.get("/api/v1/builder/builds", headers=auth("another-token"))
    assert hidden_list.json() == []

    renamed = await client.patch(
        f"/api/v1/builder/builds/{build_id}",
        headers=auth(USER_TOKEN),
        json={"name": "Renamed mock build"},
    )
    assert renamed.status_code == 200
    assert renamed.json()["name"] == "Renamed mock build"

    incomplete = await client.post(
        "/api/v1/builder/builds",
        headers=auth(USER_TOKEN),
        json={"name": "Draft", "product_ids": [ids["ryzen-5-7600"]]},
    )
    assert incomplete.status_code == 422

    deleted = await client.delete(f"/api/v1/builder/builds/{build_id}", headers=auth(USER_TOKEN))
    assert deleted.status_code == 204
    gone = await client.get(f"/api/v1/builder/builds/{build_id}", headers=auth(USER_TOKEN))
    assert gone.status_code == 404


async def test_laptop_recommendations(client: AsyncClient) -> None:
    response = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "gaming", "budget": "60000", "limit": 5},
    )
    assert response.status_code == 200, response.text
    body = response.json()

    assert body["total_candidates"] == 3
    assert body["budget_tier"] == "premium"
    assert body["scoring_version"] == "laptop-scoring-1"
    names = [item["name"] for item in body["recommendations"]]
    assert names == [
        "Lenovo Legion 5 (Ryzen 7 / RTX 4060)",
        "ASUS TUF Gaming A15 (Ryzen 7 / RTX 4050)",
    ]
    assert "laptop-ideapad-slim-3" not in [
        item["slug"] for item in body["recommendations"]
    ]
    assert all(Decimal(item["price_egp"]) <= Decimal("60000") for item in body["recommendations"])
    assert all(item["reasons"] for item in body["recommendations"])

    student = await client.get(
        "/api/v1/laptops/recommend",
        params={"use_case": "student", "budget": "30000"},
    )
    assert student.status_code == 200
    assert [item["slug"] for item in student.json()["recommendations"]] == ["laptop-ideapad-slim-3"]

    invalid = await client.get(
        "/api/v1/laptops/recommend", params={"use_case": "mining", "budget": "60000"}
    )
    assert invalid.status_code == 422


async def test_laptop_mock_honors_optional_preferences(client: AsyncClient) -> None:
    response = await client.get(
        "/api/v1/laptops/recommend",
        params={
            "use_case": "gaming",
            "budget": "60000",
            "priority": "maximum_performance",
            "ram_gb": 16,
            "gpu_preference": "nvidia",
            "screen_size": "15-16",
            "brand": "Lenovo",
        },
    )
    assert response.status_code == 200, response.text
    assert response.json()["priority"] == "maximum_performance"
    assert [item["slug"] for item in response.json()["recommendations"]] == [
        "laptop-legion-5"
    ]
