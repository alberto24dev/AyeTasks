"""
AyeTasks Backend API

A flexible task management system with infinite hierarchy,
polymorphic due dates, and horizontal authorization.

"Divide and Conquer" - Everything is a task.
"""

from contextlib import asynccontextmanager
from datetime import datetime
from typing import Any, Dict

import orjson
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import ORJSONResponse

from app.api.v1.router import router as v1_router
from app.core.config import settings
from app.db.mongodb import close_db, connect_db


class CustomORJSONResponse(ORJSONResponse):
    """Custom ORJSON response with UTC timezone serialization."""
    
    def render(self, content: Any) -> bytes:
        """Render content with proper ISO8601 datetime format including 'Z' suffix."""
        return orjson.dumps(
            content,
            option=orjson.OPT_UTC_Z | orjson.OPT_SERIALIZE_NUMPY,
        )


@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Application lifespan context manager.
    
    Handles startup and shutdown events:
    - Startup: Connect to MongoDB
    - Shutdown: Close MongoDB connection
    """
    # Startup
    await connect_db()
    yield
    # Shutdown
    await close_db()


# Create FastAPI application
app = FastAPI(
    title=settings.app_name,
    description=(
        "A flexible, blank-canvas task management system where users define "
        "their own hierarchy. Built on the 'Divide and Conquer' philosophy - "
        "everything is a task."
    ),
    version=settings.app_version,
    docs_url="/docs",
    redoc_url="/redoc",
    openapi_url="/openapi.json",
    lifespan=lifespan,
    default_response_class=CustomORJSONResponse,
)

# Configure CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include API v1 router
app.include_router(v1_router, prefix="/api/v1")


@app.get(
    "/health",
    tags=["Health"],
    summary="Health check",
    description="Check if the API is running.",
)
async def health_check() -> Dict[str, Any]:
    """
    Health check endpoint.
    
    Returns application status and version.
    """
    return {
        "status": "healthy",
        "app": settings.app_name,
        "version": settings.app_version,
    }


@app.get(
    "/",
    tags=["Root"],
    summary="Root endpoint",
    description="Welcome message and API information.",
)
async def root() -> Dict[str, Any]:
    """Root endpoint with API information."""
    return {
        "message": f"Welcome to {settings.app_name} API",
        "version": settings.app_version,
        "docs": "/docs",
        "health": "/health",
    }
