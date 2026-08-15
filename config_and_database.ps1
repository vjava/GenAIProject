# 02_config_and_database.ps1
Write-Host "Generating Configuration and Database Models..." -ForegroundColor Cyan

# Create all __init__.py files
Get-ChildItem -Path "src" -Recurse -Directory | ForEach-Object {
    New-Item -ItemType File -Force -Path "$($_.FullName)/__init__.py" | Out-Null
}

# 1. Configuration (Settings)
$settingsCode = @"
from pydantic_settings import BaseSettings, SettingsConfigDict
from pydantic import Field

class DatabaseSettings(BaseSettings):
    host: str = Field(..., env="POSTGRES_HOST")
    port: int = Field(5432, env="POSTGRES_PORT")
    database: str = Field(..., env="POSTGRES_DATABASE")
    user: str = Field(..., env="POSTGRES_USER")
    password: str = Field(..., env="POSTGRES_PASSWORD")

    @property
    def async_database_uri(self) -> str:
        return f"postgresql+asyncpg://{self.user}:{self.password}@{self.host}:{self.port}/{self.database}"

class OllamaSettings(BaseSettings):
    base_url: str = Field("http://localhost:11434", env="OLLAMA_BASE_URL")
    embedding_model: str = Field(..., env="OLLAMA_EMBEDDING_MODEL")
    embedding_dimensions: int = Field(768, env="EMBEDDING_DIMENSIONS")

class AppSettings(BaseSettings):
    env: str = Field("development", env="APP_ENV")
    log_level: str = Field("INFO", env="LOG_LEVEL")
    db: DatabaseSettings = DatabaseSettings()
    ollama: OllamaSettings = OllamaSettings()
    
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

settings = AppSettings()
"@
Set-Content -Path "src/genai_platform/config/settings.py" -Value $settingsCode

# 2. Database Session
$dbSessionCode = @"
from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker
from src.genai_platform.config.settings import settings

engine = create_async_engine(settings.db.async_database_uri, echo=False)
AsyncSessionLocal = async_sessionmaker(engine, expire_on_commit=False)

async def get_db_session():
    async with AsyncSessionLocal() as session:
        yield session
"@
Set-Content -Path "src/genai_platform/database/session.py" -Value $dbSessionCode

# 3. Database Models (Documents & Chunks)
$modelsCode = @"
import uuid
from datetime import datetime, timezone
from sqlalchemy import Column, String, DateTime, Integer, ForeignKey, JSON
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import declarative_base, relationship
from pgvector.sqlalchemy import Vector
from src.genai_platform.config.settings import settings

Base = declarative_base()

def get_utc_now():
    return datetime.now(timezone.utc)

class Document(Base):
    __tablename__ = "documents"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    filename = Column(String, nullable=False)
    checksum = Column(String, unique=True, nullable=False)
    status = Column(String, default="QUEUED")
    metadata_ = Column("metadata", JSON, default={})
    created_at = Column(DateTime(timezone=True), default=get_utc_now)

    chunks = relationship("DocumentChunk", back_populates="document", cascade="all, delete-orphan")

class DocumentChunk(Base):
    __tablename__ = "document_chunks"
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    document_id = Column(UUID(as_uuid=True), ForeignKey("documents.id"), nullable=False)
    content = Column(String, nullable=False)
    page_number = Column(Integer, nullable=True)
    embedding = Column(Vector(settings.ollama.embedding_dimensions))
    created_at = Column(DateTime(timezone=True), default=get_utc_now)

    document = relationship("Document", back_populates="chunks")
"@
Set-Content -Path "src/genai_platform/database/models/document.py" -Value $modelsCode

Write-Host "Config and Database code generated successfully!" -ForegroundColor Green