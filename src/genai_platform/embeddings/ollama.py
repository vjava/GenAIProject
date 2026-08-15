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
