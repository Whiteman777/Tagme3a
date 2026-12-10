"""Application settings loaded from environment variables."""

from decimal import Decimal
from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        case_sensitive=False,
    )

    ENVIRONMENT: str = "development"
    DEBUG: bool = True
    API_V1_PREFIX: str = "/api/v1"

    # Database. Kept as a plain string because the SQLAlchemy and arq clients
    # consume it through ``str(...)`` and Pydantic's DSN types reject literal
    # defaults under mypy.
    DATABASE_URL: str = "postgresql+asyncpg://tagme3a:tagme3a@localhost:5432/tagme3a"
    DB_ECHO: bool = False

    # Redis
    REDIS_URL: str = "redis://localhost:6379/0"

    # Meilisearch
    MEILI_URL: str = "http://localhost:7700"
    MEILI_MASTER_KEY: str = ""
    MEILI_INDEX: str = "products"

    # Optional Gemini recommendation explanations.
    GEMINI_API_KEY: str = ""
    GEMINI_MODEL: str = "gemini-4-hydrogen"
    RECOMMENDATION_AI_TIMEOUT_SECONDS: float = Field(
        default=10.0, gt=0, le=10.0
    )

    # Firebase
    FIREBASE_PROJECT_ID: str = ""
    # Path to a service-account JSON file, or the JSON content itself.
    FIREBASE_CREDENTIALS: str = ""

    # Scraping
    SCRAPER_DELAY_SECONDS: float = 1.0
    SCRAPER_TIMEOUT_SECONDS: float = 15.0
    SCRAPER_MAX_RETRIES: int = 2
    SCRAPER_USER_AGENTS: list[str] = Field(
        default_factory=lambda: [
            "Tagme3aPriceBot/1.0 (+https://github.com/Whiteman777/Tagme3a)",
        ]
    )
    STALE_AFTER_HOURS: int = 24
    SCRAPE_CRON_HOUR: int = 2  # UTC = 04:00 Egypt (no DST)
    SCRAPE_CRON_MINUTE: int = 0
    RECOMPUTE_CRON_MINUTE: int = 30
    PRICE_DROP_CRON_MINUTE: int = 45

    # Web Bot Auth (RFC 9421) for merchants that require signed agent traffic.
    # Disabled unless both the HTTPS agent directory URL and private key are set.
    WEB_BOT_AUTH_AGENT_URL: str = ""
    WEB_BOT_AUTH_PRIVATE_KEY: str = ""  # PEM content or path to a PEM file
    WEB_BOT_AUTH_KEY_ID: str = ""  # optional; derived from the JWK thumbprint
    WEB_BOT_AUTH_EXPIRES_SECONDS: int = 300

    # Scraper monitoring. Alerts are always logged; the webhook is optional.
    SCRAPER_ALERT_WEBHOOK_URL: str = ""
    SCRAPER_ALERT_FAILURE_LIMIT: int = 2
    SCRAPER_ALERT_THROTTLE_LIMIT: int = 3
    SCRAPER_ALERT_DROP_RATIO: float = 0.5

    # M3 matching (deterministic; no AI decisions)
    MATCH_AUTO_MIN: Decimal = Decimal("0.88")
    MATCH_REVIEW_MIN: Decimal = Decimal("0.72")
    MATCH_VECTOR_DIMS: int = 256

    # CORS
    CORS_ORIGINS: list[str] = Field(default_factory=lambda: ["*"])


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
