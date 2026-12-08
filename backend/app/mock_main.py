"""Standalone in-memory mock of the Tagme3a API.

Mirrors the real ``/api/v1`` contract without PostgreSQL, Firebase, Redis or
Meilisearch. Run it with:

    uvicorn app.mock_main:app --host 127.0.0.1 --port 8001

Demo auth: send ``Authorization: Bearer <token>`` to the auth/admin routes.

* ``mock-admin-token`` (or ``admin``) -> admin role
* ``mock-reviewer-token`` (or ``reviewer``) -> reviewer role
* any other token -> regular user

The real app verifies a Firebase ID token; this app only reads the bearer value.
"""

from copy import deepcopy
from dataclasses import dataclass
from datetime import UTC, datetime
from decimal import Decimal
from typing import cast

from fastapi import APIRouter, Depends, FastAPI, HTTPException, Query, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app import mock_data
from app.models.alerts import AlertMode, DevicePlatform
from app.models.catalog import ProductCategory
from app.models.user import UserRole
from app.schemas.alerts import (
    AlertCreate,
    AlertRead,
    AlertUpdate,
    AnalyticsEventCreate,
    AnalyticsEventRead,
    DeviceTokenRead,
    DeviceTokenRegister,
)
from app.schemas.auth import AuthSyncIn, UserRead
from app.schemas.builder import (
    BuildGpuPreference,
    BuildOptimizeRequest,
    BuildOptimizeResponse,
    BuildReport,
    BuildValidateRequest,
    SavedBuildCreate,
    SavedBuildRead,
    SavedBuildUpdate,
)
from app.schemas.catalog import (
    BestOffer,
    MerchantRead,
    OfferRead,
    PricePoint,
    ProductCreate,
    ProductDetail,
    ProductListItem,
    ProductPage,
    ProductUpdate,
    SortOption,
)
from app.schemas.laptop import (
    LaptopPriority,
    LaptopRecommendResponse,
    LaptopScreenSize,
    LaptopUseCase,
)
from app.services.alerts import AlertTargetError, price_drop_percent, validate_mode
from app.services.builder import PricedComponent, build_result, optimize_from_components
from app.services.builds import report_from_result
from app.services.compatibility import BUILDER_CATEGORIES, CATEGORY_ORDER
from app.services.freshness import is_stale as stale_price
from app.services.freshness import latest_verification
from app.services.pricing import best_offer_reason, freshness_cutoff, rank_offers
from app.services.recommender import (
    SCORING_VERSION,
    LaptopCandidate,
    budget_tier,
    recommend_laptops_from_candidates,
)

API_PREFIX = "/api/v1"
ADMIN_TOKENS = {"mock-admin-token", "admin"}
REVIEWER_TOKENS = {"mock-reviewer-token", "reviewer"}

_bearer = HTTPBearer(auto_error=False, description="Mock bearer token")


@dataclass
class MockUser:
    """In-memory profile matching the ``UserRead`` response shape."""

    id: int
    firebase_uid: str
    email: str | None
    phone: str | None
    display_name: str | None
    photo_url: str | None
    role: UserRole
    created_at: datetime
    last_login_at: datetime | None


@dataclass
class MockSavedBuild:
    id: int
    owner_token: str
    name: str
    product_ids: list[int]
    total_egp: Decimal | None
    compatibility: dict
    created_at: datetime
    updated_at: datetime


@dataclass
class MockAlert:
    id: int
    owner_token: str
    product_id: int
    mode: AlertMode
    target_price_egp: Decimal | None
    is_active: bool
    last_notified_at: datetime | None
    last_notified_price_egp: Decimal | None
    created_at: datetime
    updated_at: datetime


@dataclass
class MockDeviceToken:
    id: int
    owner_token: str
    token: str
    platform: DevicePlatform
    is_active: bool
    created_at: datetime
    updated_at: datetime


@dataclass
class MockAnalyticsEvent:
    id: int
    owner_token: str
    name: str
    platform: DevicePlatform
    app_version: str | None
    properties: dict
    occurred_at: datetime


@dataclass
class MockState:
    """Per-app mutable state; a fresh copy is created by :func:`create_app`."""

    products: list[mock_data.MockProduct]
    price_history: dict[int, list[PricePoint]]
    users: dict[str, MockUser]
    builds: list[MockSavedBuild]
    alerts: list[MockAlert]
    device_tokens: list[MockDeviceToken]
    analytics: list[MockAnalyticsEvent]
    next_product_id: int
    next_build_id: int
    next_alert_id: int
    next_device_token_id: int
    next_analytics_id: int


def _new_state() -> MockState:
    products = deepcopy(mock_data.PRODUCTS)
    return MockState(
        products=products,
        price_history=deepcopy(mock_data.PRICE_HISTORY),
        users={},
        builds=[],
        alerts=[],
        device_tokens=[],
        analytics=[],
        next_product_id=max(p.id for p in products) + 1,
        next_build_id=1,
        next_alert_id=1,
        next_device_token_id=1,
        next_analytics_id=1,
    )


def _state(request: Request) -> MockState:
    return request.app.state.mock


def _role_for_token(token: str) -> UserRole:
    if token in ADMIN_TOKENS:
        return UserRole.ADMIN
    if token in REVIEWER_TOKENS:
        return UserRole.REVIEWER
    return UserRole.USER


async def mock_current_user(
    request: Request,
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
) -> MockUser:
    """Replace Firebase verification with a simple demo bearer token."""
    if credentials is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Missing bearer token")

    token = credentials.credentials
    state = _state(request)
    user = state.users.get(token)
    if user is None:
        user = MockUser(
            id=len(state.users) + 1,
            firebase_uid=token,
            email=None,
            phone=None,
            display_name=None,
            photo_url=None,
            role=_role_for_token(token),
            created_at=datetime.now(UTC),
            last_login_at=None,
        )
        state.users[token] = user
    user.last_login_at = datetime.now(UTC)
    return user


async def mock_current_admin(user: MockUser = Depends(mock_current_user)) -> MockUser:
    if user.role != UserRole.ADMIN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Administrator access required.",
        )
    return user


def _offer_shape(offer: mock_data.MockOffer) -> dict:
    """Serialise an offer with its merchant (mirrors ``OfferReadShape``)."""
    return {
        "id": offer.id,
        "url": offer.url,
        "price_egp": offer.price_egp,
        "in_stock": offer.in_stock,
        "last_seen_at": offer.last_seen_at,
        "merchant": offer.merchant.model_dump(),
    }


def _visible_offers(product: mock_data.MockProduct) -> list[mock_data.MockOffer]:
    if product.category == ProductCategory.LAPTOP:
        return product.offers
    return [offer for offer in product.offers if offer.merchant.key != "2b"]


def _lowest_in_stock_price(product: mock_data.MockProduct) -> Decimal | None:
    prices = [offer.price_egp for offer in _visible_offers(product) if offer.in_stock]
    return min(prices) if prices else None


def _effective_price(product: mock_data.MockProduct) -> Decimal:
    """Infinity stands in for 'no in-stock offer' when sorting."""
    return _lowest_in_stock_price(product) or Decimal("Infinity")


def _in_stock_count(product: mock_data.MockProduct) -> int:
    return len([o for o in _visible_offers(product) if o.in_stock])


def _highest_in_stock_price(product: mock_data.MockProduct) -> Decimal | None:
    prices = [offer.price_egp for offer in _visible_offers(product) if offer.in_stock]
    return max(prices) if prices else None


def _vram_gb(product: mock_data.MockProduct) -> int | None:
    raw = product.specs.get("vram")
    if not isinstance(raw, str):
        return None
    digits = "".join(ch for ch in raw.upper().replace("GB", "") if ch.isdigit())
    return int(digits) if digits else None


def _matches_socket(product: mock_data.MockProduct, wanted: str) -> bool:
    needle = wanted.casefold()
    if str(product.specs.get("socket", "")).casefold() == needle:
        return True
    sockets = product.specs.get("sockets")
    return isinstance(sockets, str) and needle in sockets.casefold()


def _matches_ram_type(product: mock_data.MockProduct, wanted: str) -> bool:
    needle = wanted.casefold()
    return any(
        str(product.specs.get(key, "")).casefold() == needle
        for key in ("memory", "ram_type", "type")
    )


def _best_offer_rank(product: mock_data.MockProduct) -> int:
    """0 = has a freshly verified in-stock offer, 1 = otherwise."""
    verified = _product_verification(product)
    return (
        0
        if verified is not None and verified >= freshness_cutoff()
        else 1
    )


def _to_list_item(product: mock_data.MockProduct) -> ProductListItem:
    lowest = _lowest_in_stock_price(product)
    highest = _highest_in_stock_price(product)
    return ProductListItem(
        id=product.id,
        slug=product.slug,
        category=product.category,
        brand=product.brand,
        model=product.model,
        name=product.name,
        name_ar=product.name_ar,
        image_url=product.image_url,
        lowest_price_egp=lowest,
        highest_price_egp=highest,
        price_spread_egp=(
            highest - lowest if highest is not None and lowest is not None else None
        ),
        merchant_count=_in_stock_count(product),
        specs=product.specs,
    )


def _history_for(
    state: MockState, product: mock_data.MockProduct, limit: int = 50
) -> list[PricePoint]:
    points = [
        point
        for offer in _visible_offers(product)
        for point in state.price_history.get(offer.id, [])
    ]
    points.sort(key=lambda point: point.captured_at, reverse=True)
    return points[:limit]


def _to_detail(state: MockState, product: mock_data.MockProduct) -> ProductDetail:
    # The mock offer is duck-typed; pricing.py only accesses shared attributes.
    best, ranked = rank_offers(
        _visible_offers(product), product_category=product.category  # type: ignore[arg-type]
    )
    detail = ProductDetail.model_validate(_to_list_item(product))
    detail.description = product.description
    detail.specs = product.specs
    detail.lowest_price_egp = best.price_egp if best else None
    detail.offers = [
        OfferRead(**_offer_shape(offer)) for offer in cast(list[mock_data.MockOffer], ranked)
    ]
    detail.price_history = _history_for(state, product)
    if best:
        detail.best_offer = BestOffer(
            **_offer_shape(cast(mock_data.MockOffer, best)),
            reason=best_offer_reason(best),  # type: ignore[arg-type]
            sponsored=False,
        )
    return detail


def _priced_component(product: mock_data.MockProduct) -> PricedComponent:
    best, _ = rank_offers(
        _visible_offers(product), product_category=product.category  # type: ignore[arg-type]
    )
    if best is None:
        return PricedComponent(product=product, price_egp=None)
    return PricedComponent(
        product=product,
        price_egp=best.price_egp,
        merchant_key=best.merchant.key,
        offer_url=best.url,
    )


def _select_components(state: MockState, product_ids: list[int]) -> list[PricedComponent]:
    unique_ids = list(dict.fromkeys(product_ids))
    if not unique_ids:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="Select at least one component.",
        )
    if len(unique_ids) != len(product_ids):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="The same product id cannot be selected twice.",
        )

    active = {product.id: product for product in state.products if product.is_active}
    missing = sorted(set(unique_ids) - set(active))
    if missing:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=f"Unknown or inactive product id(s): {', '.join(map(str, missing))}",
        )

    components: list[PricedComponent] = []
    categories: set[ProductCategory] = set()
    for product_id in unique_ids:
        product = active[product_id]
        if product.category not in BUILDER_CATEGORIES:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail=(
                    f"{product.name} is a {product.category.value} product and cannot be "
                    "used in a PC build."
                ),
            )
        if product.category in categories:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail=f"Only one {product.category.value} component can be selected.",
            )
        categories.add(product.category)
        components.append(_priced_component(product))

    return sorted(
        components,
        key=lambda item: (CATEGORY_ORDER[item.product.category], item.product.id),
    )


def _saved_report(state: MockState, row: MockSavedBuild) -> BuildReport:
    try:
        components = _select_components(state, row.product_ids)
    except HTTPException:
        return BuildReport.model_validate(row.compatibility)
    return report_from_result(build_result(components))


def _to_saved_read(row: MockSavedBuild, report: BuildReport) -> SavedBuildRead:
    return SavedBuildRead(
        id=row.id,
        name=row.name,
        product_ids=list(row.product_ids),
        created_at=row.created_at,
        updated_at=row.updated_at,
        report=report,
    )


def _require_savable(report: BuildReport) -> None:
    if not report.complete or not report.compatible:
        messages = [issue.message for issue in report.issues if issue.severity == "error"]
        messages += [issue.message for issue in report.issues if issue.code == "MISSING_COMPONENT"]
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="Only a complete compatible build can be saved. " + " ".join(messages),
        )


def _laptop_candidates(state: MockState) -> tuple[list[LaptopCandidate], int]:
    candidates: list[LaptopCandidate] = []
    unpriced = 0
    for product in state.products:
        if not product.is_active or product.category != ProductCategory.LAPTOP:
            continue
        best, _ = rank_offers(
            _visible_offers(product), product_category=product.category  # type: ignore[arg-type]
        )
        if best is None:
            unpriced += 1
            continue
        candidates.append(
            LaptopCandidate(
                product=product,
                price_egp=best.price_egp,
                merchant_key=best.merchant.key,
                offer_url=best.url,
            )
        )
    return candidates, unpriced


def _product_best_offer(
    state: MockState, product: mock_data.MockProduct
) -> mock_data.MockOffer | None:
    best, _ = rank_offers(
        _visible_offers(product), product_category=product.category  # type: ignore[arg-type]
    )
    return cast(mock_data.MockOffer | None, best)


def _product_verification(product: mock_data.MockProduct) -> datetime | None:
    return latest_verification(_visible_offers(product))  # type: ignore[arg-type]


def _product_is_stale(product: mock_data.MockProduct) -> bool:
    return stale_price(_product_verification(product))


def _to_alert_read(state: MockState, row: MockAlert) -> AlertRead:
    product = next((p for p in state.products if p.id == row.product_id), None)
    if product is None:
        raise HTTPException(status_code=404, detail="Product not found")
    best = _product_best_offer(state, product)
    current = best.price_egp if best else None
    merchant_key = best.merchant.key if best else None
    offer_url = best.url if best else None
    history = state.price_history.get(best.id, []) if best else []
    prices = [point.price_egp for point in history]
    return AlertRead(
        id=row.id,
        product_id=product.id,
        product_slug=product.slug,
        product_name=product.name,
        product_name_ar=product.name_ar,
        image_url=product.image_url,
        mode=row.mode,
        target_price_egp=row.target_price_egp,
        current_price_egp=current,
        merchant_key=merchant_key,
        offer_url=offer_url,
        drop_percent=price_drop_percent(current, prices) if current is not None else 0.0,
        last_checked_at=_product_verification(product),
        is_stale=_product_is_stale(product),
        is_active=row.is_active,
        last_notified_at=row.last_notified_at,
        last_notified_price_egp=row.last_notified_price_egp,
        created_at=row.created_at,
        updated_at=row.updated_at,
    )


router = APIRouter(prefix=API_PREFIX)


@router.get("/products", response_model=ProductPage, tags=["catalog"], summary="Search products")
async def list_products(
    request: Request,
    q: str | None = Query(default=None, description="Arabic or English search terms"),
    category: ProductCategory | None = None,
    brand: str | None = None,
    min_price: Decimal | None = Query(default=None, ge=0),
    max_price: Decimal | None = Query(default=None, ge=0),
    merchant: str | None = Query(default=None, description="Merchant key"),
    in_stock: bool | None = Query(
        default=None,
        description="true = at least one in-stock offer, false = no in-stock offers",
    ),
    socket: str | None = Query(
        default=None, max_length=64, description="CPU socket facet, e.g. AM5"
    ),
    ram_type: str | None = Query(
        default=None,
        max_length=32,
        description="Memory generation facet, e.g. DDR5 (matches memory/ram_type/type specs)",
    ),
    min_vram_gb: int | None = Query(
        default=None, ge=0, le=1024, description="Minimum GPU VRAM in GB"
    ),
    sort: SortOption = SortOption.PRICE_ASC,
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
) -> ProductPage:
    products = [p for p in _state(request).products if p.is_active]

    if q:
        needle = q.casefold()
        products = [
            p
            for p in products
            if any(
                needle in (value or "").casefold()
                for value in (p.name, p.name_ar, p.brand, p.model, p.slug)
            )
        ]
    if category:
        products = [p for p in products if p.category == category]
    if brand:
        products = [p for p in products if brand.casefold() in p.brand.casefold()]
    if min_price is not None:
        products = [
            p
            for p in products
            if (price := _lowest_in_stock_price(p)) is not None and price >= min_price
        ]
    if max_price is not None:
        products = [
            p
            for p in products
            if (price := _lowest_in_stock_price(p)) is not None and price <= max_price
        ]
    if merchant:
        products = [p for p in products if any(o.merchant.key == merchant for o in p.offers)]
    if in_stock is not None:
        products = [
            p for p in products if (_in_stock_count(p) > 0) is in_stock
        ]
    if socket and socket.strip():
        products = [p for p in products if _matches_socket(p, socket.strip())]
    if ram_type and ram_type.strip():
        products = [p for p in products if _matches_ram_type(p, ram_type.strip())]
    if min_vram_gb is not None:
        products = [
            p
            for p in products
            if (vram := _vram_gb(p)) is not None and vram >= min_vram_gb
        ]

    if sort == SortOption.PRICE_DESC:
        products.sort(key=lambda p: (-_effective_price(p), p.id))
    elif sort == SortOption.RECENCY:
        products.sort(key=lambda p: (-p.created_at.timestamp(), p.id))
    elif sort == SortOption.NAME:
        products.sort(key=lambda p: (p.name.casefold(), p.id))
    elif sort == SortOption.POPULARITY:
        products.sort(
            key=lambda p: (-_in_stock_count(p), _effective_price(p), p.id)
        )
    elif sort == SortOption.BEST_OFFER:
        products.sort(
            key=lambda p: (
                _best_offer_rank(p),
                _effective_price(p),
                -_in_stock_count(p),
                p.id,
            )
        )
    else:
        products.sort(key=lambda p: (_effective_price(p), p.id))

    total = len(products)
    start = (page - 1) * page_size
    return ProductPage(
        items=[_to_list_item(p) for p in products[start : start + page_size]],
        total=total,
        page=page,
        page_size=page_size,
        query=q,
        search_backend="memory",
    )


@router.get(
    "/products/merchants",
    response_model=list[MerchantRead],
    tags=["catalog"],
    summary="List active merchants",
)
async def list_merchants() -> list[MerchantRead]:
    return [merchant for merchant in mock_data.MERCHANTS if merchant.is_active]


@router.get(
    "/products/{slug}",
    response_model=ProductDetail,
    tags=["catalog"],
    summary="Product detail with offers",
)
async def get_product(slug: str, request: Request) -> ProductDetail:
    state = _state(request)
    product = next((p for p in state.products if p.slug == slug and p.is_active), None)
    if product is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Product not found")
    return _to_detail(state, product)


@router.get(
    "/products/{product_id}/price-history",
    response_model=list[PricePoint],
    tags=["catalog"],
    summary="Price points for a product",
)
async def price_history(
    request: Request,
    product_id: int,
    limit: int = Query(default=50, ge=1, le=500),
) -> list[PricePoint]:
    state = _state(request)
    product = next((p for p in state.products if p.id == product_id), None)
    if product is None:
        return []
    return _history_for(state, product, limit)


@router.post(
    "/auth/sync",
    response_model=UserRead,
    tags=["auth"],
    summary="Upsert local profile after sign-in",
)
async def sync_profile(
    payload: AuthSyncIn, user: MockUser = Depends(mock_current_user)
) -> MockUser:
    """Fill any empty profile fields, mirroring the real ``/auth/sync``."""
    for field, value in payload.model_dump(exclude_unset=True).items():
        if value is not None and getattr(user, field, None) in (None, ""):
            setattr(user, field, value)
    return user


@router.get("/auth/me", response_model=UserRead, tags=["auth"], summary="Current user profile")
async def read_me(user: MockUser = Depends(mock_current_user)) -> MockUser:
    return user


@router.post(
    "/admin/products",
    response_model=ProductDetail,
    tags=["admin"],
    status_code=status.HTTP_201_CREATED,
    summary="Create a product",
)
async def create_product(
    request: Request,
    data: ProductCreate,
    _admin: MockUser = Depends(mock_current_admin),
) -> ProductDetail:
    state = _state(request)
    if any(p.slug == data.slug for p in state.products):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A product with this slug already exists",
        )
    product = mock_data.MockProduct(
        id=state.next_product_id,
        slug=data.slug,
        category=data.category,
        brand=data.brand,
        model=data.model,
        name=data.name,
        name_ar=data.name_ar,
        description=data.description,
        image_url=data.image_url,
        specs=data.specs,
        is_active=True,
        created_at=datetime.now(UTC),
        offers=[],
    )
    state.next_product_id += 1
    state.products.append(product)
    return _to_detail(state, product)


@router.patch(
    "/admin/products/{product_id}",
    response_model=ProductDetail,
    tags=["admin"],
    summary="Update a product",
)
async def update_product(
    request: Request,
    product_id: int,
    data: ProductUpdate,
    _admin: MockUser = Depends(mock_current_admin),
) -> ProductDetail:
    state = _state(request)
    product = next((p for p in state.products if p.id == product_id), None)
    if product is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Product not found")
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(product, field, value)
    return _to_detail(state, product)


@router.delete(
    "/admin/products/{product_id}",
    tags=["admin"],
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete a product",
)
async def delete_product(
    request: Request,
    product_id: int,
    _admin: MockUser = Depends(mock_current_admin),
) -> None:
    state = _state(request)
    product = next((p for p in state.products if p.id == product_id), None)
    if product is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Product not found")
    state.products.remove(product)
    for offer in product.offers:
        state.price_history.pop(offer.id, None)


@router.post(
    "/builder/validate",
    response_model=BuildReport,
    tags=["builder"],
    summary="Check a selection for compatibility and price it",
)
async def validate_build(request: Request, data: BuildValidateRequest) -> BuildReport:
    components = _select_components(_state(request), data.product_ids)
    return report_from_result(build_result(components))


@router.post(
    "/builder/optimize",
    response_model=BuildOptimizeResponse,
    tags=["builder"],
    summary="Suggest compatible builds inside a budget",
)
async def optimize_build(request: Request, data: BuildOptimizeRequest) -> BuildOptimizeResponse:
    state = _state(request)
    components = [
        _priced_component(product)
        for product in state.products
        if product.is_active and product.category in BUILDER_CATEGORIES
    ]
    results = optimize_from_components(
        components,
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
    return BuildOptimizeResponse(
        budget_egp=data.budget_egp,
        use_case=data.use_case,
        builds=[report_from_result(result) for result in results],
    )


@router.post(
    "/builder/builds",
    response_model=SavedBuildRead,
    tags=["builder"],
    status_code=status.HTTP_201_CREATED,
    summary="Save a complete compatible build",
)
async def save_build(
    request: Request,
    data: SavedBuildCreate,
    user: MockUser = Depends(mock_current_user),
) -> SavedBuildRead:
    state = _state(request)
    components = _select_components(state, data.product_ids)
    report = report_from_result(build_result(components))
    _require_savable(report)
    now = datetime.now(UTC)
    row = MockSavedBuild(
        id=state.next_build_id,
        owner_token=user.firebase_uid,
        name=data.name,
        product_ids=list(dict.fromkeys(data.product_ids)),
        total_egp=report.total_egp,
        compatibility=report.model_dump(mode="json"),
        created_at=now,
        updated_at=now,
    )
    state.next_build_id += 1
    state.builds.append(row)
    return _to_saved_read(row, report)


def _user_build(state: MockState, user: MockUser, build_id: int) -> MockSavedBuild:
    row = next(
        (
            build
            for build in state.builds
            if build.id == build_id and build.owner_token == user.firebase_uid
        ),
        None,
    )
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Saved build not found")
    return row


@router.get(
    "/builder/builds",
    response_model=list[SavedBuildRead],
    tags=["builder"],
    summary="List the current user's saved builds",
)
async def list_builds(
    request: Request, user: MockUser = Depends(mock_current_user)
) -> list[SavedBuildRead]:
    state = _state(request)
    rows = [row for row in state.builds if row.owner_token == user.firebase_uid]
    rows.sort(key=lambda row: (row.created_at, row.id), reverse=True)
    return [_to_saved_read(row, _saved_report(state, row)) for row in rows]


@router.get(
    "/builder/builds/{build_id}",
    response_model=SavedBuildRead,
    tags=["builder"],
    summary="Read one saved build with live pricing",
)
async def read_build(
    request: Request, build_id: int, user: MockUser = Depends(mock_current_user)
) -> SavedBuildRead:
    state = _state(request)
    row = _user_build(state, user, build_id)
    return _to_saved_read(row, _saved_report(state, row))


@router.patch(
    "/builder/builds/{build_id}",
    response_model=SavedBuildRead,
    tags=["builder"],
    summary="Rename or replace the components of a saved build",
)
async def patch_build(
    request: Request,
    build_id: int,
    data: SavedBuildUpdate,
    user: MockUser = Depends(mock_current_user),
) -> SavedBuildRead:
    state = _state(request)
    row = _user_build(state, user, build_id)
    fields = data.model_dump(exclude_unset=True)
    if fields.get("name") is not None:
        row.name = fields["name"]
    if fields.get("product_ids") is not None:
        components = _select_components(state, fields["product_ids"])
        report = report_from_result(build_result(components))
        _require_savable(report)
        row.product_ids = list(dict.fromkeys(fields["product_ids"]))
        row.total_egp = report.total_egp
        row.compatibility = report.model_dump(mode="json")
    row.updated_at = datetime.now(UTC)
    return _to_saved_read(row, _saved_report(state, row))


@router.delete(
    "/builder/builds/{build_id}",
    tags=["builder"],
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete one of the current user's saved builds",
)
async def remove_build(
    request: Request, build_id: int, user: MockUser = Depends(mock_current_user)
) -> None:
    state = _state(request)
    row = _user_build(state, user, build_id)
    state.builds.remove(row)


@router.get(
    "/laptops/recommend",
    response_model=LaptopRecommendResponse,
    tags=["laptops"],
    summary="Rank laptops for a use case inside a budget",
)
async def recommend_laptops_endpoint(
    request: Request,
    use_case: LaptopUseCase = Query(description="Target workload"),
    budget: Decimal = Query(gt=0, le=10_000_000, description="Maximum price in EGP"),
    limit: int = Query(default=3, ge=1, le=10),
    priority: LaptopPriority = Query(default=LaptopPriority.BALANCED),
    ram_gb: int | None = Query(default=None, gt=0, le=256),
    storage_gb: int | None = Query(default=None, gt=0, le=16384),
    gpu_preference: BuildGpuPreference | None = Query(default=None),
    screen_size: LaptopScreenSize | None = Query(default=None),
    brand: str | None = Query(default=None, min_length=1, max_length=80),
    local_warranty: bool = Query(default=False),
    pickup_or_shipping: bool = Query(default=False),
) -> LaptopRecommendResponse:
    candidates, unpriced = _laptop_candidates(_state(request))
    result = recommend_laptops_from_candidates(
        candidates,
        use_case=use_case,
        budget_egp=budget,
        limit=limit,
        priority=priority,
        ram_gb=ram_gb,
        storage_gb=storage_gb,
        gpu_preference=gpu_preference,
        screen_size=screen_size,
        brand=brand,
        local_warranty=local_warranty,
        pickup_or_shipping=pickup_or_shipping,
        unpriced_candidates=unpriced,
    )
    return LaptopRecommendResponse(
        use_case=use_case,
        priority=priority,
        budget_egp=budget,
        budget_tier=budget_tier(budget),
        scoring_version=SCORING_VERSION,
        total_candidates=result.total_candidates,
        insufficient_data=result.insufficient_data,
        unpriced_candidates=result.unpriced_candidates,
        recommendations=list(result.recommendations),
    )


def _user_alert(state: MockState, user: MockUser, alert_id: int) -> MockAlert:
    row = next(
        (
            alert
            for alert in state.alerts
            if alert.id == alert_id and alert.owner_token == user.firebase_uid
        ),
        None,
    )
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Alert not found")
    return row


def _user_device_token(state: MockState, user: MockUser, token_id: int) -> MockDeviceToken:
    row = next(
        (
            token
            for token in state.device_tokens
            if token.id == token_id and token.owner_token == user.firebase_uid
        ),
        None,
    )
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Device token not found")
    return row


@router.post(
    "/alerts",
    response_model=AlertRead,
    tags=["alerts"],
    status_code=status.HTTP_201_CREATED,
    summary="Subscribe to a price-drop alert",
)
async def create_alert_endpoint(
    request: Request,
    data: AlertCreate,
    user: MockUser = Depends(mock_current_user),
) -> AlertRead:
    state = _state(request)
    product = next((p for p in state.products if p.id == data.product_id and p.is_active), None)
    if product is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Product not found")

    existing = next(
        (
            a
            for a in state.alerts
            if a.product_id == data.product_id and a.owner_token == user.firebase_uid
        ),
        None,
    )
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="You already watch this product",
        )

    try:
        validate_mode(data.mode, data.target_price_egp)
    except AlertTargetError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=str(exc),
        ) from exc

    now = datetime.now(UTC)
    row = MockAlert(
        id=state.next_alert_id,
        owner_token=user.firebase_uid,
        product_id=data.product_id,
        mode=data.mode,
        target_price_egp=data.target_price_egp,
        is_active=True,
        last_notified_at=None,
        last_notified_price_egp=None,
        created_at=now,
        updated_at=now,
    )
    state.next_alert_id += 1
    state.alerts.append(row)
    return _to_alert_read(state, row)


@router.get(
    "/alerts",
    response_model=list[AlertRead],
    tags=["alerts"],
    summary="List the current user's price alerts",
)
async def list_alerts_endpoint(
    request: Request, user: MockUser = Depends(mock_current_user)
) -> list[AlertRead]:
    state = _state(request)
    rows = [row for row in state.alerts if row.owner_token == user.firebase_uid]
    return [_to_alert_read(state, row) for row in rows]


@router.patch(
    "/alerts/{alert_id}",
    response_model=AlertRead,
    tags=["alerts"],
    summary="Change the mode, target or enabled state of an alert",
)
async def update_alert_endpoint(
    request: Request,
    alert_id: int,
    data: AlertUpdate,
    user: MockUser = Depends(mock_current_user),
) -> AlertRead:
    state = _state(request)
    row = _user_alert(state, user, alert_id)
    fields = data.model_dump(exclude_unset=True)
    mode = fields.get("mode", row.mode)
    target = fields.get("target_price_egp", row.target_price_egp)
    if "mode" in fields and "target_price_egp" not in fields:
        target = None if mode == AlertMode.ANY_DROP else row.target_price_egp
    try:
        validate_mode(mode, target)
    except AlertTargetError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=str(exc),
        ) from exc

    row.mode = mode
    row.target_price_egp = target
    if "is_active" in fields and fields["is_active"] is not None:
        row.is_active = bool(fields["is_active"])
    row.updated_at = datetime.now(UTC)
    return _to_alert_read(state, row)


@router.delete(
    "/alerts/{alert_id}",
    tags=["alerts"],
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Delete one of the current user's alerts",
)
async def delete_alert_endpoint(
    request: Request,
    alert_id: int,
    user: MockUser = Depends(mock_current_user),
) -> None:
    state = _state(request)
    row = _user_alert(state, user, alert_id)
    state.alerts.remove(row)


@router.post(
    "/device-tokens",
    response_model=DeviceTokenRead,
    tags=["alerts"],
    status_code=status.HTTP_201_CREATED,
    summary="Register or refresh an FCM registration token",
)
async def register_device_token_endpoint(
    request: Request,
    data: DeviceTokenRegister,
    user: MockUser = Depends(mock_current_user),
) -> DeviceTokenRead:
    state = _state(request)
    now = datetime.now(UTC)
    # Upsert by token so a shared device follows the latest signed-in user
    existing = next((t for t in state.device_tokens if t.token == data.token), None)
    if existing is not None:
        existing.owner_token = user.firebase_uid
        existing.platform = data.platform
        existing.is_active = True
        existing.updated_at = now
        return DeviceTokenRead(
            id=existing.id,
            token=existing.token,
            platform=existing.platform,
            is_active=existing.is_active,
            created_at=existing.created_at,
            updated_at=existing.updated_at,
        )
    row = MockDeviceToken(
        id=state.next_device_token_id,
        owner_token=user.firebase_uid,
        token=data.token,
        platform=data.platform,
        is_active=True,
        created_at=now,
        updated_at=now,
    )
    state.next_device_token_id += 1
    state.device_tokens.append(row)
    return DeviceTokenRead(
        id=row.id,
        token=row.token,
        platform=row.platform,
        is_active=row.is_active,
        created_at=row.created_at,
        updated_at=row.updated_at,
    )


@router.get(
    "/device-tokens",
    response_model=list[DeviceTokenRead],
    tags=["alerts"],
    summary="List the current user's device tokens",
)
async def list_device_tokens_endpoint(
    request: Request, user: MockUser = Depends(mock_current_user)
) -> list[DeviceTokenRead]:
    state = _state(request)
    rows = [row for row in state.device_tokens if row.owner_token == user.firebase_uid]
    return [
        DeviceTokenRead(
            id=row.id,
            token=row.token,
            platform=row.platform,
            is_active=row.is_active,
            created_at=row.created_at,
            updated_at=row.updated_at,
        )
        for row in rows
    ]


@router.delete(
    "/device-tokens/{token_id}",
    tags=["alerts"],
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Remove one of the current user's device tokens",
)
async def delete_device_token_endpoint(
    request: Request,
    token_id: int,
    user: MockUser = Depends(mock_current_user),
) -> None:
    state = _state(request)
    row = _user_device_token(state, user, token_id)
    state.device_tokens.remove(row)


@router.post(
    "/analytics/events",
    response_model=AnalyticsEventRead,
    tags=["analytics"],
    status_code=status.HTTP_201_CREATED,
    summary="Record one product analytics event",
)
async def record_analytics_event_endpoint(
    request: Request,
    data: AnalyticsEventCreate,
    user: MockUser = Depends(mock_current_user),
) -> AnalyticsEventRead:
    state = _state(request)
    now = datetime.now(UTC)
    row = MockAnalyticsEvent(
        id=state.next_analytics_id,
        owner_token=user.firebase_uid,
        name=data.name.value,
        platform=data.platform,
        app_version=data.app_version,
        properties=data.properties,
        occurred_at=now,
    )
    state.next_analytics_id += 1
    state.analytics.append(row)
    return AnalyticsEventRead(
        id=row.id,
        name=row.name,
        platform=row.platform,
        app_version=row.app_version,
        properties=row.properties,
        occurred_at=row.occurred_at,
    )


def create_app() -> FastAPI:
    """Build a mock app with a fresh in-memory catalog on every call."""
    application = FastAPI(
        title="Tagme3a Mock API",
        description="In-memory mock of the Tagme3a API — no external services required.",
        version="0.1.0",
        docs_url="/docs",
        openapi_url="/openapi.json",
    )
    application.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    application.state.mock = _new_state()
    application.include_router(router)

    @application.get("/health", tags=["meta"], summary="Liveness probe")
    async def health() -> dict[str, object]:
        return {
            "status": "ok",
            "service": "tagme3a-mock-api",
            "version": "0.1.0",
            "mock": True,
        }

    @application.get("/ready", tags=["meta"], summary="Readiness probe")
    async def ready() -> dict[str, object]:
        return {"status": "ready", "mode": "in-memory"}

    return application


app = create_app()
