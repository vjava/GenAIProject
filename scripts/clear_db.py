import asyncio
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text
from src.genai_platform.config.settings import settings

async def clear_db():
    engine = create_async_engine(settings.db.async_database_uri)
    async with engine.begin() as conn:
        await conn.execute(text("DROP TABLE IF EXISTS document_chunks CASCADE;"))
        await conn.execute(text("DROP TABLE IF EXISTS documents CASCADE;"))
        await conn.execute(text("CREATE EXTENSION IF NOT EXISTS vector;"))
    await engine.dispose()
    print("Old tables dropped cleanly.")

if __name__ == "__main__":
    asyncio.run(clear_db())
