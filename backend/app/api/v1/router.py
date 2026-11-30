"""Aggregated v1 router."""

from fastapi import APIRouter

from app.api.v1 import admin, auth, builder, laptops, products, review

api_router = APIRouter()
api_router.include_router(auth.router)
api_router.include_router(products.router)
api_router.include_router(builder.router)
api_router.include_router(laptops.router)
api_router.include_router(admin.router)
api_router.include_router(review.router)
