"""
Reads .env
"""
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):

    database_url: str = ""

    session_ttl_days: int = 30

    xp_per_level: int = 100
    hp_gain_per_level: float = 0.05
    atk_gain_per_level: float = 0.05

    cors_origins: str = "http://127.0.0.1:8060"

    model_config = SettingsConfigDict(
        env_file=".env",
        extra="ignore"
    )

    @property
    def allowed_origins(self) -> list[str]:
        return [
            origin.strip()
            for origin in self.cors_origins.split(",")
            if origin.strip()
        ]


settings = Settings()