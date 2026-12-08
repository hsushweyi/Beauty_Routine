"""
Skincare Routine Timer & Logger Backend Entry Point (FastAPI Server)။
NFR-4.1 အရ Security Headers နှင့် Optional Cloud Sync (NFR-3.2) တို့ကို ပံ့ပိုးပေးသည်။
"""

from contextlib import asynccontextmanager
from typing import AsyncIterator

from fastapi import FastAPI, Request, Response
from fastapi.middleware.cors import CORSMiddleware

from app.config.database import DatabaseManager, get_settings
from app.routes.routine_routes import router as routine_router


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
    """Server စတင်ချိန်တွင် MongoDB ချိတ်ဆက်ပြီး ပိတ်ချိန်တွင် စနစ်တကျ ဖြတ်တောက်သည်။"""
    await DatabaseManager.connect()
    try:
        yield
    finally:
        await DatabaseManager.disconnect()


settings = get_settings()

app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description="Offline-First Skincare Routine Timer & Logger App အတွက် Optional Cloud Sync Backend API",
    lifespan=lifespan,
)

# CORS Middleware သတ်မှတ်ခြင်း
origins = [o.strip() for o in settings.cors_origins.split(",") if o.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins or ["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.middleware("http")
async def add_security_headers(request: Request, call_next) -> Response:
    """
    NFR-4.1: HTTP Security Header များ (HSTS, No-Sniff) ထည့်သွင်းပေးသည်။
    """
    response = await call_next(request)
    response.headers["Strict-Transport-Security"] = "max-age=31536000; includeSubDomains"
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    return response


app.include_router(routine_router)


if __name__ == "__main__":
    import ssl
    import uvicorn

    # NFR-4.1: Production တွင် TLS 1.3 SSL Certificate ဖြင့် Server ဖွင့်လှစ်ခြင်း
    uvicorn_kwargs = {"host": "0.0.0.0", "port": 8000}
    if settings.tls_enabled and settings.ssl_certfile and settings.ssl_keyfile:
        uvicorn_kwargs["ssl_certfile"] = settings.ssl_certfile
        uvicorn_kwargs["ssl_keyfile"] = settings.ssl_keyfile
        uvicorn_kwargs["ssl_version"] = ssl.PROTOCOL_TLS_SERVER
    uvicorn.run("app.main:app", **uvicorn_kwargs)
