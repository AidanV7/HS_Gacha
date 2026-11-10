from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import settings
from .database import pool

from .routes_auth import router as auth_router
from .routes_users import router as users_router
from .routes_characters import router as characters_router


@asynccontextmanager
async def lifespan(app: FastAPI):

    pool.open()

    try:
        yield

    finally:
        pool.close()


app = FastAPI(
    title="hs-gacha API",
    version="1.0.0",
    lifespan=lifespan
)


app.add_middleware(
    CORSMiddleware,

    allow_origins=settings.allowed_origins,

    allow_credentials=False,

    allow_methods=[
        "GET",
        "POST",
        "OPTIONS"
    ],

    allow_headers=[
        "Authorization",
        "Content-Type"
    ]
)


app.include_router(auth_router)
app.include_router(users_router)
app.include_router(characters_router)


@app.get("/health")
def health():

    return {
        "status": "ok"
    }
