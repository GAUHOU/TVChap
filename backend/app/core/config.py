from functools import lru_cache

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "TVChap API"
    app_env: str = "development"
    api_v1_prefix: str = "/api/v1"
    database_url: str = "postgresql+asyncpg://tvchap:replace-me@127.0.0.1:5432/tvchap_db"
    redis_url: str = "redis://localhost:6379/0"
    cors_origins: str = ""
    jwt_secret_key: str = "local-development-only-change-this-key-before-deployment"
    access_token_minutes: int = 15
    refresh_token_days: int = 30
    trial_duration_seconds: int = 300
    public_api_url: str = "http://127.0.0.1:8000/api/v1"
    minio_endpoint: str = "http://127.0.0.1:9000"
    minio_access_key: str = ""
    minio_secret_key: str = ""
    minio_bucket: str = "tvchap-media"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @model_validator(mode="after")
    def validate_production_secret(self) -> "Settings":
        if self.app_env.lower() == "production" and self.jwt_secret_key.startswith("local-development-only"):
            raise ValueError("JWT_SECRET_KEY must be changed before production")
        if len(self.jwt_secret_key) < 32:
            raise ValueError("JWT_SECRET_KEY must contain at least 32 characters")
        return self

    @property
    def allowed_origins(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
