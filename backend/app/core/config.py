from pydantic_settings import BaseSettings, SettingsConfigDict
from typing import List

class Settings(BaseSettings):
    PROJECT_NAME: str = "NutriDiet API"
    API_V1_STR: str = "/api"
    SECRET_KEY: str = "38b72e597c5aefcd37cf6619e917d092cde864b912f208ad3bde29a2472bc239"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 7 # 7 days
    
    # Database (defaults to SQLite if not provided in .env or environment)
    DATABASE_URL: str = "sqlite:///./nutridiet.db"
    
    # CORS Origins
    BACKEND_CORS_ORIGINS: List[str] = ["*"]

    model_config = SettingsConfigDict(
        case_sensitive=True,
        env_file=".env",
        extra="ignore"
    )

settings = Settings()
