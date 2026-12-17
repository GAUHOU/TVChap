from fastapi import APIRouter

from app.api.v1.routes import admin, admin_catalog, auth, catalog, health, media, playback, subscriptions, users

api_router = APIRouter()
api_router.include_router(health.router, tags=["health"])
api_router.include_router(auth.router)
api_router.include_router(catalog.router)
api_router.include_router(subscriptions.router)
api_router.include_router(playback.router)
api_router.include_router(admin_catalog.router)
api_router.include_router(admin.router)
api_router.include_router(media.router)
api_router.include_router(users.router)
