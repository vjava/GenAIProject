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
