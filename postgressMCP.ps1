Write-Host "Creating PostgreSQL MCP Server..." -ForegroundColor Cyan

$postgresMcpCode = @"
import asyncio
import structlog
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text
from src.genai_platform.config.settings import settings

logger = structlog.get_logger(__name__)

class PostgresMCPServer:
    def __init__(self):
        self.engine = create_async_engine(settings.db.async_database_uri)

    async def execute_readonly_query(self, query: str) -> dict:
        # Security Guard: Allow only SELECT queries
        clean_query = query.strip().lower()
        if not clean_query.startswith("select"):
            return {"error": "Security Policy Violation: Only read-only SELECT queries are allowed."}

        async with self.engine.connect() as conn:
            try:
                result = await conn.execute(text(query))
                rows = [dict(row._mapping) for row in result.fetchall()]
                return {"status": "SUCCESS", "rows": rows, "count": len(rows)}
            except Exception as e:
                logger.error("mcp_postgres_query_error", error=str(e))
                return {"status": "ERROR", "message": str(e)}

    async def get_table_schema(self) -> dict:
        query = \"\"\"
            SELECT table_name, column_name, data_type 
            FROM information_schema.columns 
            WHERE table_schema = 'public';
        \"\"\"
        return await self.execute_readonly_query(query)
"@

New-Item -ItemType Directory -Force -Path "mcp_servers/postgres" | Out-Null
Set-Content -Path "mcp_servers/postgres/server.py" -Value $postgresMcpCode
New-Item -ItemType File -Path "mcp_servers/postgres/__init__.py" -Force
Write-Host "PostgreSQL MCP Server created successfully!" -ForegroundColor Green