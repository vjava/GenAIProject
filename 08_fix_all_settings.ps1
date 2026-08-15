# 1. create setup script
$script = @"
import os

settings_code = '''import os
from pydantic_settings import BaseSettings, SettingsConfigDict
from pydantic import Field

class DatabaseSettings(BaseSettings):
    host: str = Field("localhost", validation_alias="POSTGRES_HOST")
    port: int = Field(5432, validation_alias="POSTGRES_PORT")
    database: str = Field("genai_db", validation_alias="POSTGRES_DATABASE")
    user: str = Field("genai_user", validation_alias="POSTGRES_USER")
    password: str = Field("super_secret_password", validation_alias="POSTGRES_PASSWORD")
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    @property
    def async_database_uri(self) -> str:
        return f"postgresql+asyncpg://{self.user}:{self.password}@{self.host}:{self.port}/{self.database}"

class OllamaSettings(BaseSettings):
    base_url: str = Field("http://localhost:11434", validation_alias="OLLAMA_BASE_URL")
    embedding_model: str = Field("nomic-embed-text", validation_alias="OLLAMA_EMBEDDING_MODEL")
    embedding_dimensions: int = Field(768, validation_alias="EMBEDDING_DIMENSIONS")
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

class RAGSettings(BaseSettings):
    max_context_chunks: int = Field(5, validation_alias="MAX_CONTEXT_CHUNKS")
    similarity_threshold: float = Field(0.75, validation_alias="SIMILARITY_THRESHOLD")
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

class LLMSettings(BaseSettings):
    base_url: str = Field("https://api.enterprise-llm-provider.com/v1", validation_alias="LLM_BASE_URL")
    model: str = Field("enterprise-gpt-4o", validation_alias="LLM_MODEL")
    api_key: str = Field("your_llm_api_key", validation_alias="LLM_API_KEY")
    timeout: float = Field(60.0, validation_alias="LLM_TIMEOUT")
    max_tokens: int = Field(4096, validation_alias="LLM_MAX_TOKENS")
    temperature: float = Field(0.0, validation_alias="LLM_TEMPERATURE")
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

class AppSettings(BaseSettings):
    env: str = Field("development", validation_alias="APP_ENV")
    log_level: str = Field("INFO", validation_alias="LOG_LEVEL")
    db: DatabaseSettings = Field(default_factory=DatabaseSettings)
    ollama: OllamaSettings = Field(default_factory=OllamaSettings)
    rag: RAGSettings = Field(default_factory=RAGSettings)
    llm: LLMSettings = Field(default_factory=LLMSettings)

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

settings = AppSettings()
'''

os.makedirs("src/genai_platform/config", exist_ok=True)
with open("src/genai_platform/config/settings.py", "w", encoding="utf-8") as f:
    f.write(settings_code)

print("SUCCESS: settings.py written successfully!")
"@

Set-Content -Path "write_settings.py" -Value $script

# 2. run the python script
python write_settings.py