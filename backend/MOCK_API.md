# Standalone mock API

An in-memory mock of the Tagme3a API for client development and tests. It needs
**no PostgreSQL, Firebase, Redis or Meilisearch**.

## Run

```bash
cd backend
uv run uvicorn app.mock_main:app --host 127.0.0.1 --port 8001 --reload
```

Interactive docs: <http://127.0.0.1:8001/docs>

## Endpoints

| Method | Path | Auth | Notes |
|---|---|---|---|
| `GET` | `/health`, `/ready` | no | Meta probes (`service: tagme3a-mock-api`) |
| `GET` | `/api/v1/products` | no | `q`, `category`, `brand`, `min_price`, `max_price`, `merchant`, `in_stock`, `socket`, `ram_type`, `min_vram_gb`, `sort`, `page`, `page_size` |
| `GET` | `/api/v1/products/merchants` | no | Active merchants |
| `GET` | `/api/v1/products/{slug}` | no | Ranked offers + best offer + price history |
| `GET` | `/api/v1/products/{product_id}/price-history` | no | `limit` (1–500) |
| `GET` | `/api/v1/laptops/recommend` | no | `use_case`, `budget`, `limit` (1–10) → ranked, explained laptops |
| `POST` | `/api/v1/alerts` | yes | Create a price watch; `any_drop` or `target_price` + `target_price_egp` |
| `GET` | `/api/v1/alerts` | yes | Current user's alerts with live price/staleness metadata |
| `PATCH` | `/api/v1/alerts/{id}` | yes | Change mode, target or `is_active` |
| `DELETE` | `/api/v1/alerts/{id}` | yes | Delete; other users get 404 |
| `POST` | `/api/v1/device-tokens` | yes | Upsert an FCM token; shared device follows the latest signed-in user |
| `GET` | `/api/v1/device-tokens` | yes | Current user's active/inactive tokens |
| `DELETE` | `/api/v1/device-tokens/{id}` | yes | Delete; other users get 404 |
| `POST` | `/api/v1/analytics/events` | yes | First-party product event; bounded scalar `properties` (≤ 24 keys) |
| `POST` | `/api/v1/builder/validate` | no | Compatibility report + priced total for component ids |
| `POST` | `/api/v1/builder/optimize` | no | Budget + use case → deterministic compatible builds |
| `POST` | `/api/v1/builder/builds` | yes | Save a complete compatible build |
| `GET` | `/api/v1/builder/builds` | yes | Current user's saved builds |
| `GET` | `/api/v1/builder/builds/{id}` | yes | One saved build with live prices |
| `PATCH` | `/api/v1/builder/builds/{id}` | yes | Rename or replace components |
| `DELETE` | `/api/v1/builder/builds/{id}` | yes | Delete; other users get 404 |
| `POST` | `/api/v1/auth/sync` | yes | Fill empty profile fields |
| `GET` | `/api/v1/auth/me` | yes | Current in-memory profile |
| `POST` | `/api/v1/admin/products` | admin | 201 / 409 on duplicate slug |
| `PATCH` | `/api/v1/admin/products/{id}` | admin | Partial update |
| `DELETE` | `/api/v1/admin/products/{id}` | admin | 204 |

## Demo auth

Send `Authorization: Bearer <token>`. No real Firebase verification happens.

- `mock-admin-token` (or `admin`) → `admin`
- `mock-reviewer-token` (or `reviewer`) → `reviewer`
- any other token → `user`

Example:

```bash
curl -H 'Authorization: Bearer mock-admin-token' http://127.0.0.1:8001/api/v1/auth/me
```

## Behaviour notes

- 18 products across CPU/GPU/motherboard/RAM/PSU/case/cooler/storage/laptop,
  each with four merchant offers and three price-history points per offer.
- Best-offer selection reuses the **production** `app.services.pricing` rules:
  cheapest in-stock, fresh, high-confidence offer. Amazon offers are deliberately
  out of stock so the eligibility gate is visible.
- Builder validate/optimize and saved builds reuse the **production**
  compatibility and optimizer code. Saved builds are scoped to the demo bearer
  token; a different token cannot read or delete them.
- Laptop recommendations reuse the **production** `app.services.recommender`
  weights, tier tables and pricing gates, so the mock ranking matches a freshly
  seeded PostgreSQL catalog.
- Product list/detail responses include `last_verified_at` and `is_stale`;
  the mock uses the production `app.services.freshness` rules with
  `STALE_AFTER_HOURS`.
- List items also expose `highest_price_egp` and `price_spread_egp` (highest
  minus lowest in-stock offer). `merchant_count` counts in-stock offers only.
- Facets filter canonical specs: `socket` matches `specs.socket` (and any socket
  listed in a cooler's comma-separated `specs.sockets`), `ram_type` matches
  `specs.memory`, `specs.ram_type` or `specs.type`, and `min_vram_gb` keeps rows
  whose curated `specs.vram` (`"8GB"`, `"12GB"`, ...) is at least that size.
  `in_stock=true` keeps products with at least one in-stock offer; `false`
  returns the ones with none.
- `sort` accepts `price_asc`, `price_desc`, `recency`, `name`, `popularity`
  (in-stock merchant count desc, then cheapest) and `best_offer` (freshly
  verified offers first, then cheapest). The production API uses the same
  ordering rules.
- Alerts and device tokens are scoped to the demo bearer token. The mock does
  **not** send push messages; it only stores the registration tokens so clients
  can exercise the full endpoint contract offline.
- Arabic search terms work (e.g. `q=جيجابايت`).
- State lives per app process; restart resets all catalog edits and profiles.
- `create_app()` from `app.mock_main` returns a fresh isolated instance, used by
  the tests in `tests/test_mock_api.py`.

## Verify

```bash
cd backend
uv run ruff check .
uv run pytest -q -p no:logging
```
