from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse

from app.api.v1 import admin, ask, auth, public, rewards
from app.config import settings


def create_app() -> FastAPI:
    app = FastAPI(
        title="Kanha AI: Your Gita Companion API",
        version="0.1.0",
        description="Prototype FastAPI backend with Hybrid RAG, Wisdom Credits, Guardrails, and Admin controls.",
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=list(settings.cors_origins) if settings.is_production else ["*"],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    app.include_router(public.router, prefix="/api/v1", tags=["Public"])
    app.include_router(auth.router, prefix="/api/v1", tags=["Auth"])
    app.include_router(ask.router, prefix="/api/v1", tags=["Ask"])
    app.include_router(rewards.router, prefix="/api/v1", tags=["Rewards"])
    app.include_router(admin.router, prefix="/api/v1", tags=["Admin"])

    @app.get("/", include_in_schema=False)
    def root() -> JSONResponse:
        return JSONResponse({"app": "Kanha AI", "docs": "/docs", "admin": "/admin"})

    @app.get("/admin", include_in_schema=False)
    def admin_page() -> FileResponse:
        return FileResponse(settings.admin_dir / "index.html")

    return app


app = create_app()
