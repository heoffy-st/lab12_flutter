from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    gemini_api_key: str
    gemini_model: str = "gemini-2.5-flash"
    firebase_service_account: str
    cors_origins: str = "http://localhost"

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


settings = Settings()
