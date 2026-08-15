Write-Host "Creating Database Initialization and Migration Script..." -ForegroundColor Cyan

# 1. Create DB Setup script
$initDbCode = @"
import asyncio
import structlog
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text
from src.genai_platform.config.settings import settings
from src.genai_platform.database.models.document import Base

logger = structlog.get_logger(__name__)

async def init_db():
    logger.info("initializing_database")
    engine = create_async_engine(settings.db.async_database_uri, echo=True)
    
    async with engine.begin() as conn:
        # Enable pgvector extension
        logger.info("enabling_pgvector_extension")
        await conn.execute(text("CREATE EXTENSION IF NOT EXISTS vector;"))
        
        # Create all tables
        logger.info("creating_database_tables")
        await conn.run_sync(Base.metadata.create_all)

    logger.info("database_initialization_completed")
    await engine.dispose()

if __name__ == "__main__":
    asyncio.run(init_db())
"@
Set-Content -Path "scripts/init_db.py" -Value $initDbCode

Write-Host "Database migration script generated successfully!" -ForegroundColor Green