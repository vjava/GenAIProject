from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker
from src.genai_platform.config.settings import settings

engine = create_async_engine(settings.db.async_database_uri, echo=False)
AsyncSessionLocal = async_sessionmaker(engine, expire_on_commit=False)

async def get_db_session():
    async with AsyncSessionLocal() as session:
        yield session
