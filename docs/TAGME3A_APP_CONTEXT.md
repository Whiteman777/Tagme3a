# Tagme3a (تجميعة) — App and Project Context

This document is the factual context pack for explaining Tagme3a, preparing its
presentation, writing project materials, or onboarding someone to the product.
It describes the current Flutter app and backend as represented by this
workspace; it is not a claim that every backend capability is exposed in the
mobile UI or deployed publicly.

**Last context review:** 2026-12-10  
**Project:** Tagme3a / تجميعة  
**Repository:** `Whiteman777/Tagme3a`

## 1. Product summary

Tagme3a is a bilingual Flutter app for people shopping for PC hardware and
laptops in Egypt. It brings product discovery, local EGP offer comparison,
guided desktop-build recommendations, compatibility-aware manual building,
laptop recommendations, favorites, and saved builds into one product.

The central user value is to help people make more informed hardware choices:

- Find products and compare merchant offers.
- Get a suggested PC build or laptop based on budget and needs.
- Check component compatibility and understand warnings.
- Save recommendations/builds and return to them later.

The app is an MVP in active development. The mobile app has been run locally
against a development API; production hosting and public launch readiness must
not be implied.

## 2. Audience and problem

Typical users include:

- First-time PC builders who need help selecting compatible parts.
- Gamers balancing price and performance.
- Students and professionals choosing laptops for a budget and workload.
- Hardware shoppers comparing the same product across local stores.

The product addresses the effort involved in comparing scattered local prices,
choosing a device for a specific need, and avoiding incompatible desktop parts.
Use these as qualitative user problems; no user research figures or market-size
numbers are provided here.

## 3. Product identity and design system

### Brand

- Product name: **Tagme3a**; Arabic name: **تجميعة**.
- Market and currency context: Egypt and Egyptian pounds (EGP).
- Presentation-ready positioning: **PC builder, laptop recommender, and local
  hardware price-comparison app**.
- The project team reference identifies the **Digital Egypt Pioneers
  Initiative (DEPI)** logo. Treat that as affiliation/branding context, not as
  proof of a particular team member's contribution.

### Current app theme

Use the visual system from `lib/core/theme/app_colors.dart` and
`lib/core/theme/app_theme.dart`:

| Use | Color |
|---|---|
| Primary blue | `#1F4BF5` |
| Dark/deep blue | `#1233C7` / `#0B1B5C` |
| Bright lime accent | `#C8F451` |
| Soft blue surface | `#EDF2FF` |
| App background | `#F4F6FB` |
| Main text | `#0F1833` |
| Secondary text | `#3C4767` |
| Muted text | `#7B849D` |
| Card surface | White |

The UI uses Material 3, the Cairo font, rounded cards, subtle dividers and
shadows, blue gradients, and lime for emphasis. The app supports English and
Arabic localization, including Arabic right-to-left layouts. Presentation
mockups should follow this style and must be labeled as mockups if they are not
real screenshots.

## 4. Mobile app structure

The Flutter code is organized feature-first under `lib/features/`. It uses
Flutter Bloc/Cubit for presentation state, repositories and data sources to
separate UI from APIs, Shared Preferences for selected local state, and
Firebase services for authentication when configured.

### Startup and authentication flow

The startup flow is:

1. Splash screen.
2. Onboarding when onboarding has not been completed.
3. Authentication screen when there is no signed-in user or persisted guest
   state.
4. Main app shell after authentication or when an existing guest state is
   present.

Authentication UI supports email/password sign-up and sign-in, Google sign-in,
and password reset. Firebase owns credentials; the backend can verify Firebase
ID tokens and maintain its own user/role records.

The visible “Continue as guest” entry was removed. Existing persisted guest
state is still recognized by routing; do not describe the current screen as
offering a guest sign-up button.

If Firebase cannot initialize for a platform, the app is designed not to block
catalog browsing; authentication can remain unavailable.

### Main navigation

The bottom navigation has four areas:

1. **Home** — product discovery and featured/catalog content.
2. **Store** — browse and search the catalog, with filters and sorting.
3. **My Builds / تجميعاتي** — saved desktop builds and laptop
   recommendations.
4. **Account** — profile, favorites entry, language, app information, and
   sign-out when signed in.

A raised center button opens the guided **Finder** flow. There is no separate
Laptop tab in the main navigation.

### Main mobile features

#### Home and Store

- Home content is derived from product/catalog data where the API supplies it.
- Store supports product browsing/search and catalog filters such as category,
  brand, merchant, price, stock, and supported hardware facets.
- Product imagery and offer information are shown when available; the UI has
  artwork fallbacks.

#### Product details

- Displays product information, available offers/merchant links, and price
  history when provided by the API.
- The top-bar Share and Compare actions were removed.
- Price-alert/notification controls were removed from the current mobile UI.
- Laptop products have a product-save flow for adding a laptop recommendation
  snapshot to My Builds.
- Product and laptop comparison functionality exists elsewhere in the app;
  do not imply that the removed product-detail toolbar actions remain.

#### Finder recommendations

The Finder is a guided workflow for either desktop PCs or laptops. It collects
a budget, device type, intended use, priorities, and relevant preferences, then
calls the matching API:

- Desktop: `POST /api/v1/builder/optimize`.
- Laptop: `GET /api/v1/laptops/recommend`.

The desktop request can include priorities and preferences such as RAM,
storage, GPU, warranty, or delivery-related constraints when supported. Laptop
preferences include workload/use case, budget, priority, RAM, storage, GPU,
screen size, brand, and selected shopping preferences.

Recommendations may disclose when a choice is over budget. The app must show
the excess clearly instead of describing an over-budget option as within
budget. When a laptop recommendation is saved successfully from Finder, the
flow returns to Home.

#### Manual PC Builder

- Users choose parts by component slot and can inspect available catalog
  options.
- The builder calculates estimated power and compatibility warnings as parts
  change.
- Auto-optimization can fill suitable empty slots and may suggest a PSU
  upgrade.
- An unknown specification should produce an uncertainty/warning, not a
  fabricated compatibility guarantee.

#### Saved builds and favorites

- My Builds stores desktop build and laptop recommendation snapshots.
- Saved build persistence uses local storage and backend synchronization when
  a Firebase ID token is available. Without a token, local storage is used.
- New Finder desktop snapshots include component image URLs. Laptop snapshots
  retain product ID/model and image URL when supplied. If a saved laptop image
  URL is missing, the UI attempts to resolve its artwork from the current
  laptop catalog by ID or model name; artwork falls back gracefully if no
  image is available.
- The Account page shows the current saved-build count and no longer previews
  a recent build.
- Favorites are stored locally through app preferences; they are not the same
  thing as server-synchronized saved-build recommendations.
- The Account favorites entry opens the separate favorites list.

#### Account and current mobile exclusions

The Account area currently includes profile/account access, language selection,
favorites access, the About Tagme3a panel, and sign-out when applicable. The
About panel explains the app, its features, and the changeability of prices and
stock.

The following items were removed from the current Account/mobile UI and must
not be presented as active mobile features:

- Price alerts and notification UI / push registration flow.
- Price-history shortcut in Account (price history can still appear in product
  details/Store where supported).
- Comparisons, listing review, Help & Support, and backend connection test
  shortcuts from Account.
- The Account recent-build preview.

Backend alert, device-token, analytics, admin, and review modules may still
exist. Their backend existence does not mean they are currently available in
the mobile UI.

## 5. Recommendation and compatibility behavior

### Desktop recommendation

The backend optimizer builds candidates from available catalog products and
evaluates them against the request. It returns compatible suggestions and
budget guidance. Its selection logic is deterministic; it is not an
unconstrained generative-AI build designer.

### Laptop recommendation

Laptop recommendations are ranked deterministically from the catalog using
budget, use case, priorities, preferences, and the hardware specifications
available for each product. The response can include score breakdowns,
specification coverage, offer details, and budget guidance. Missing data can
limit confidence or recommendation quality.

### Manual compatibility checks

Rules use curated product specifications and cover constraints such as:

- CPU socket versus motherboard socket.
- CPU/board/RAM memory generation and RAM type.
- Motherboard form factor versus case support.
- GPU length versus case clearance.
- Cooler height versus case clearance.
- Storage interface support.
- Estimated system load, recommended PSU capacity, and GPU power connectors.

An incomplete parts list is distinguished from a complete build. Unknown
specifications surface as warnings rather than being silently guessed. The
backend and Flutter builder both have compatibility-related logic; the API
remains an important validation boundary for saved complete builds.

### Optional AI explanations — not AI decisions

The backend can optionally call Gemini to select among server-generated
recommendation claim IDs and source IDs. The server renders the final
bilingual explanation from trusted claims. The model does **not** choose
products, alter rankings/scores/prices, decide compatibility, or create
untrusted source URLs. When AI is not configured or unavailable, deterministic
fallback explanations are used.

The matcher, compatibility rules, product matching, laptop ranking, and
builder optimization are deterministic. Do not market the core recommendation
or compatibility decisions as AI-generated.

## 6. Backend and APIs

The backend is a Python/FastAPI service under `backend/`, organized into API
routers, schemas, SQLAlchemy models, services, migrations, scrapers, workers,
and tests. Configuration is environment-based.

### Core infrastructure

The backend project is designed around:

- FastAPI and versioned REST endpoints.
- PostgreSQL with SQLAlchemy async and Alembic migrations.
- pgvector for optional candidate recall in listing matching.
- Redis and arq for background work and scheduled jobs.
- Meilisearch for product search/indexing where configured.
- Firebase Admin verification for Firebase ID tokens.
- Optional Gemini explanation selection behind a backend-only secret.

These are project components/configuration, not proof that every service is
currently reachable in a public deployment. Do not expose secrets or copy
credential values into this document, a slide, or a prompt.

### API capabilities

Representative current v1 API groups include:

| Endpoint | Purpose |
|---|---|
| `GET /api/v1/products` | Search/browse with query, category, brand, merchant, price, stock, facets, sorting, and pagination. |
| `GET /api/v1/products/merchants` | List active merchants. |
| `GET /api/v1/products/{slug}` | Product detail and offers. |
| `GET /api/v1/products/{product_id}/price-history` | Price-history points. |
| `POST /api/v1/builder/validate` | Validate a selected component set and report price/compatibility. |
| `POST /api/v1/builder/optimize` | Generate compatible desktop recommendations for a request. |
| `/api/v1/builder/builds` | Authenticated saved complete-build operations. |
| `/api/v1/builder/recommendations` | Authenticated saved desktop/laptop recommendation snapshots. |
| `GET /api/v1/laptops/recommend` | Rank laptop candidates for budget/use/preferences. |
| `/api/v1/auth/sync`, `/api/v1/auth/me` | Sync/inspect backend user profile from verified Firebase auth. |
| `/api/v1/alerts`, `/api/v1/device-tokens`, `/api/v1/analytics/events` | Backend alert/token/analytics capabilities; not currently wired as user-facing mobile notification features. |
| `/api/v1/admin/review/*` | Reviewer/admin listing review operations. |
| `/api/v1/admin/scrapers/*` | Admin scraper health and manual run operations. |

Authenticated endpoints use Firebase ID tokens; backend roles can distinguish
users, reviewers, and admins. User-owned records are scoped to the authenticated
user.

### Main data entities

The backend model/migration set covers concepts including:

- Users and roles.
- Canonical products, normalized specifications, merchants, and offers.
- Price-history points and offer freshness.
- Raw scrape snapshots, staged listings, scrape runs, match suggestions, and
  learned aliases.
- Saved builds and saved recommendation snapshots.
- Price alerts, device tokens, and analytics events.

The canonical product and merchant offer are distinct: several merchant offers
can refer to one normalized product.

## 7. Catalog collection and matching

### Merchant adapters and categories

The backend includes adapters for:

- Sigma.
- Compumarts.
- Nekhely.
- 2B.

Tracked catalog categories include CPUs, GPUs, motherboards, RAM, PSUs, cases,
coolers, storage, and laptops. Actual fresh product availability varies by
merchant and category.

### Collection boundaries and politeness

The price collector is scoped to public, robots-allowed merchant category and
listing HTML. It does not collect personal data and is not intended to visit
cart, checkout, account, admin, or transactional paths.

The collector is configured for:

- An identifying Tagme3a bot User-Agent.
- A default 1-second inter-request delay.
- Respect for robots rules and `Retry-After` on throttling responses.
- Per-merchant pagination caps and deduplication.
- Request signing with Web Bot Auth when required/configured, including
  `robots.txt` requests.
- Environment-managed private keys; only public JWK material is published.

Compumarts has encountered HTTP 429 throttling and requires merchant access
approval/coordination for reliable operation. Treat its offer coverage as a
known external risk; do not promise complete or uninterrupted coverage.

### Listing matching pipeline

The matching pipeline is broadly:

1. Fetch an allowed listing page and retain a raw snapshot.
2. Parse and stage listing metadata.
3. Normalize titles, brands, categories, and known specifications.
4. Reject unsafe candidate matches with hard gates for category/model/variant,
   capacity, bundle, and known hardware conflicts.
5. Score remaining candidates deterministically using RapidFuzz and learned
   aliases.
6. Auto-match only above a configured confidence threshold; retain
   lower-confidence suggestions for reviewer decisions.
7. Preserve manual reviewer decisions and use approved aliases to improve
   future matching.

Optional pgvector hashed-trigram recall can suggest extra review candidates;
vector similarity alone cannot publish an offer. The exact thresholds are
environment configuration and should not be presented as product quality
metrics.

### Freshness and offer recomputation

- Worker recomputation publishes eligible offers and updates price history.
- Freshness uses the scrape snapshot timestamp (`fetched_at`), not the later
  recomputation time.
- Offers without a fresh sighting are marked stale after the configured
  freshness window (currently 24 hours by default).
- Re-running recomputation over an old snapshot must not make an old offer look
  newly observed.

Configured scheduled work is:

- `scrape_all`: 02:00 UTC.
- `recompute_offers_job`: 02:30 UTC.
- `price_drop_notify_job`: 02:45 UTC.

These are worker schedules/configuration; execution in a production
environment is not established by the existence of the schedule.

## 8. Security, privacy, and trust

- Firebase owns login credentials; the backend verifies ID tokens and manages
  its own user records and roles.
- API credentials and optional AI/Web Bot Auth private keys belong in
  environment/secret storage, never in Flutter source or presentation
  materials.
- Public scraping scope is listing/category pages only and excludes personal
  and transactional paths.
- Product matching and compatibility decisions are deterministic and
  auditable.
- Price and availability are time-sensitive; an offer can become stale, so
  users should confirm details with the merchant.
- Optional AI explanations are constrained to trusted pre-computed facts and
  source IDs.

## 9. Current product state and boundaries

### Implemented in the mobile app

- English and Arabic UI with Cairo font and RTL support.
- Onboarding, sign-in/sign-up, Google authentication where Firebase is
  configured, and password reset.
- Home and Store product discovery.
- Product details, merchant offers, and price history where available.
- Guided desktop/laptop Finder.
- Manual desktop builder with compatibility/power feedback.
- Saved desktop/laptop recommendation cards and favorites.
- Product/laptop comparison surfaces.
- Account profile, language, favorites access, About panel, and saved-build
  count.

### Exists in backend but is not currently a mobile promise

- Price-alert CRUD, FCM device-token operations, analytics events, and scheduled
  price-drop notification work.
- Admin/reviewer queue and scraper operations.

Their backend implementation should not be described as active mobile push
notifications or as end-user admin tools.

### Known constraints and launch risks

- Production hosting, database operations, search service operations, secrets
  management, monitoring, rate limits, privacy/legal review, and release
  operations still need completion before a public launch.
- Fresh offer coverage depends on merchant availability, access, and scrape
  success; some categories can be sparse.
- Compumarts throttling/access approval is an external dependency.
- Product specs and images may be absent or incomplete; display warnings and
  fallbacks rather than fabricating data.
- The project has not established public production traffic or user metrics.
- The README is still a generic Flutter starter. `docs/PLAN.md` contains
  historical/planned architecture language and may describe ideas that are not
  current; prefer the current source code and this context document when
  describing the implementation.

## 10. Team and contributions

The project team reference supplied for the presentation lists:

| Team member(s) | Contribution listed |
|---|---|
| Osama | Auth, splash, and onboarding |
| Abdullah | Auth, Profile, and Home screen |
| Abdelrahman & Aua | Store and form screens |
| Ahmed | The remaining screens and features |
| Youssef | Backend and AI integration |

Preserve the provided spelling and attribution unless the team confirms
corrections. The responsibilities overlap; do not rewrite them as exclusive
ownership or infer additional contributions.

## 11. Presentation-generation guidance

For a presentation based on this document:

- Use exactly 16 slides if following the current requested presentation
  outline: cover; team/contributions; problem; solution; audiences; app
  overview; user journey; Finder; recommendations; manual builder; catalog and
  prices; My Builds and favorites; account/auth; architecture; data pipeline,
  safeguards, and limits; roadmap/closing.
- Use the team table above on slide 2. The DEPI logo is affiliation context,
  not contributor evidence.
- Match the Tagme3a palette and Cairo-like typography described above.
- Prefer real app screenshots from the current build. If none are available,
  create clearly labeled, faithful mockups.
- Never invent product prices, catalog counts, user numbers, merchant
  approvals, team members, testimonials, availability guarantees, or
  deployment status.
- Label roadmap work as planned, not shipped. Explicitly distinguish mobile
  user-facing features from backend-only capabilities.
- Do not claim the recommender or compatibility engine is AI-driven. If
  optional AI explanations are mentioned, describe their narrow role accurately.
- Explain technical concepts briefly: for example, pgvector supports candidate
  retrieval, while deterministic rules and scores make matching and
  compatibility decisions.
- End with a realistic roadmap: improve fresh catalog coverage, complete
  external merchant access where possible, harden production operations, and
  verify the end-to-end app/backend experience.

## 12. Useful source locations

Use these current source files as implementation references; source code takes
precedence over historical descriptions:

- App composition and live/mock repositories:
  `lib/core/di/app_dependencies.dart`
- Startup and Firebase initialization: `lib/main.dart`
- App gate and navigation shell:
  `lib/app/app_gate.dart`,
  `lib/features/navigation/presentation/pages/app_shell.dart`
- Theme and colors:
  `lib/core/theme/app_theme.dart`,
  `lib/core/theme/app_colors.dart`
- Finder requests/results:
  `lib/features/finder/`
- Manual builder and compatibility feedback:
  `lib/features/builder/`
- Saved-build API/cache logic:
  `lib/features/saved_builds/data/saved_build_repository.dart`
- Favorites local state:
  `lib/features/favorites/presentation/bloc/favorites_cubit.dart`
- Backend API routes:
  `backend/app/api/v1/`
- Backend compatibility, matching, recommender, and explanation services:
  `backend/app/services/`
- Scraper adapters and Web Bot Auth:
  `backend/app/scrapers/`
- Worker jobs and cron:
  `backend/app/workers/`
- Backend environment-variable names (no secrets):
  `backend/.env.example`
