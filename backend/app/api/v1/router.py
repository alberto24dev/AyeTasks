"""
API v1 router aggregating all endpoint routers.
"""

from fastapi import APIRouter

from app.api.v1.endpoints import auth, tasks

router = APIRouter()

# Include all endpoint routers
router.include_router(auth.router)
router.include_router(tasks.router)
