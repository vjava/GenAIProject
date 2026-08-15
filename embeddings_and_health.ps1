# 03_embeddings_and_health.ps1
Write-Host "Generating Embedding Provider and Health Check..." -ForegroundColor Cyan

# 1. Base Embedding Interface
$baseEmbedCode = @"
from abc import ABC, abstractmethod
from typing import List

class EmbeddingProvider(ABC):
    @abstractmethod
    async def embed_text(self, text: str) -> List[float]:
        pass
        
    @abstractmethod
    async def health_check(self) -> bool:
        pass
"@
Set-Content -Path "src/genai_platform/embeddings/base.py" -Value $baseEmbedCode

# 2. Ollama Implementation
$ollamaCode = @"
import httpx
import structlog
from typing import List
from src.genai_platform.embeddings.base import EmbeddingProvider
from src.genai_platform.config.settings import settings

logger = structlog.get_logger(__name__)

class OllamaEmbeddingProvider(EmbeddingProvider):
    def __init__(self):
        self.base_url = settings.ollama.base_url
        self.model = settings.ollama.embedding_model
        self.dimensions = settings.ollama.embedding_dimensions

    async def embed_text(self, text: str) -> List[float]:
        async with httpx.AsyncClient() as client:
            try:
                response = await client.post(
                    f"{self.base_url}/api/embeddings",
                    json={"model": self.model, "prompt": text},
                    timeout=30.0
                )
                response.raise_for_status()
                embedding = response.json().get("embedding", [])
                
                if len(embedding) != self.dimensions:
                    raise ValueError(f"Dimension mismatch. Expected {self.dimensions}, got {len(embedding)}")
                    
                return embedding
            except Exception as e:
                logger.error("ollama_embedding_error", error=str(e))
                raise

    async def health_check(self) -> bool:
        async with httpx.AsyncClient() as client:
            try:
                response = await client.get(self.base_url, timeout=5.0)
                return response.status_code == 200
            except:
                return False
"@
Set-Content -Path "src/genai_platform/embeddings/ollama.py" -Value $ollamaCode

# 3. Health Check Script
$healthCode = @"
import asyncio
import structlog
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text
from src.genai_platform.config.settings import settings
from src.genai_platform.embeddings.ollama import OllamaEmbeddingProvider

logger = structlog.get_logger()

async def check_systems():
    logger.info("checking_systems_health")
    
    # Check PostgreSQL
    try:
        engine = create_async_engine(settings.db.async_database_uri)
        async with engine.connect() as conn:
            await conn.execute(text("SELECT 1"))
            logger.info("postgres_health", status="UP")
    except Exception as e:
        logger.error("postgres_health", status="DOWN", error=str(e))

    # Check Ollama
    ollama = OllamaEmbeddingProvider()
    is_up = await ollama.health_check()
    if is_up:
        logger.info("ollama_health", status="UP", model=settings.ollama.embedding_model)
    else:
        logger.error("ollama_health", status="DOWN")

if __name__ == "__main__":
    asyncio.run(check_systems())
"@
Set-Content -Path "scripts/health_check.py" -Value $healthCode

Write-Host "Embeddings and Health Check code generated successfully!" -ForegroundColor Green