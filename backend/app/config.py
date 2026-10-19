from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    database_url: str = "postgresql+psycopg://musicmind:musicmind@localhost:5432/musicmind"
    cors_origins: list[str] = ["http://localhost:8080"]

@lru_cache
def settings() -> Settings:
    return Settings()
