from pathlib import Path
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, inspect
from alembic.config import Config
from alembic import command
from app.config import Settings
from app.main import create_app

def test_health_and_contract():
    with TestClient(create_app(Settings(database_url="sqlite://"))) as client:
        assert client.get("/api/v1/health").json() == {"status": "ok", "api_version": "v1"}
        assert client.get("/api/v1/ready").status_code == 200
        assert client.get("/api/v1/projects").status_code == 404
        assert "/api/v1/health" in client.get("/openapi.json").json()["paths"]

def test_readiness_failure_is_sanitized(tmp_path):
    url = "sqlite:///" + (tmp_path / "missing" / "db.sqlite").as_posix()
    with TestClient(create_app(Settings(database_url=url))) as client:
        response = client.get("/api/v1/ready")
        assert response.status_code == 503
        assert response.json() == {"detail": "Database unavailable"}

def test_cors():
    with TestClient(create_app(Settings(database_url="sqlite://"))) as client:
        assert client.get("/api/v1/health", headers={"Origin": "http://localhost:8080"}).headers["access-control-allow-origin"] == "http://localhost:8080"
        assert "access-control-allow-origin" not in client.get("/api/v1/health", headers={"Origin": "https://untrusted.example"}).headers

def test_migration_roundtrip(tmp_path, monkeypatch):
    from app.config import settings
    url = "sqlite:///" + (tmp_path / "db.sqlite").as_posix()
    monkeypatch.setenv("DATABASE_URL", url)
    settings.cache_clear()
    config = Config(str(Path(__file__).resolve().parents[1] / "alembic.ini"))
    try:
        command.upgrade(config, "head")
        engine = create_engine(url)
        assert {"users", "projects", "user_settings"}.issubset(inspect(engine).get_table_names())
        engine.dispose()
        command.downgrade(config, "base")
        engine = create_engine(url)
        assert "projects" not in inspect(engine).get_table_names()
        engine.dispose()
    finally:
        settings.cache_clear()
