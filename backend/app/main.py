from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from sqlalchemy import create_engine, text
from sqlalchemy.exc import SQLAlchemyError
from app.config import Settings, settings

class Health(BaseModel):
    status: str
    api_version: str = "v1"

class Ready(BaseModel):
    status: str

def create_app(config: Settings | None = None) -> FastAPI:
    config = config or settings()
    engine = create_engine(config.database_url, pool_pre_ping=True)

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        yield
        engine.dispose()

    app = FastAPI(title="MusicMind AI", version="0.1.0", lifespan=lifespan)
    app.add_middleware(CORSMiddleware, allow_origins=config.cors_origins, allow_methods=["GET"], allow_headers=["Content-Type"])

    @app.get("/api/v1/health", response_model=Health)
    def health() -> Health:
        return Health(status="ok")

    @app.get("/api/v1/ready", response_model=Ready)
    def ready() -> Ready:
        try:
            with engine.connect() as connection:
                connection.execute(text("SELECT 1"))
        except SQLAlchemyError:
            raise HTTPException(status_code=503, detail="Database unavailable") from None
        return Ready(status="ready")

    return app

app = create_app()
