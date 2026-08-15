import asyncio
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text
from src.genai_platform.config.settings import settings

async def check():
    engine = create_async_engine(settings.db.async_database_uri)
    async with engine.connect() as conn:
        res1 = await conn.execute(text("SELECT count(*) from documents;"))
        res2 = await conn.execute(text("SELECT count(*) from document_chunks;"))
        print(f"Total Documents in DB: {res1.scalar()}")
        print(f"Total Chunks in DB: {res2.scalar()}")
    await engine.dispose()

if __name__ == "__main__":
    asyncio.run(check())
