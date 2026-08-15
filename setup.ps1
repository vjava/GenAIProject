# 01_setup_project.ps1
Write-Host "Setting up Project Directories and Dependencies..." -ForegroundColor Cyan

# 1. Create Directory Structure
$dirs = @(
    "apps/api/routes", "apps/ingestion", "apps/workers",
    "src/genai_platform/agents", "src/genai_platform/orchestration",
    "src/genai_platform/rag", "src/genai_platform/llm",
    "src/genai_platform/embeddings", "src/genai_platform/mcp",
    "src/genai_platform/database/repositories", "src/genai_platform/database/models",
    "src/genai_platform/documents", "src/genai_platform/security",
    "src/genai_platform/observability", "src/genai_platform/config",
    "mcp_servers/postgres", "mcp_servers/databricks",
    "clients", "scripts", "tests/unit"
)
foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

# 2. Create pyproject.toml
$tomlContent = @"
[tool.poetry]
name = "enterprise-genai-platform"
version = "0.1.0"
description = "Production-Grade Multi-Agent Generative AI Platform"
authors = ["AI Architecture Team <admin@enterprise.com>"]
readme = "README.md"
packages = [{include = "genai_platform", from = "src"}]

[tool.poetry.dependencies]
python = "^3.12"
fastapi = {extras = ["all"], version = "^0.111.0"}
uvicorn = "^0.30.1"
pydantic = "^2.7.4"
pydantic-settings = "^2.3.4"
sqlalchemy = {extras = ["asyncio"], version = "^2.0.31"}
asyncpg = "^0.29.0"
alembic = "^1.13.1"
pgvector = "^0.3.1"
langgraph = "^0.1.1"
langchain-core = "^0.2.9"
httpx = "^0.27.0"
mcp = "^0.1.0"
structlog = "^24.2.0"
PyMuPDF = "^1.24.5"
fpdf2 = "^2.7.9"

[build-system]
requires = ["poetry-core"]
build-backend = "poetry.core.masonry.api"
"@
Set-Content -Path "pyproject.toml" -Value $tomlContent

# 3. Create .env file
$envContent = @"
APP_ENV=development
LOG_LEVEL=INFO
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
POSTGRES_DATABASE=genai_db
POSTGRES_USER=genai_user
POSTGRES_PASSWORD=super_secret_password
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_EMBEDDING_MODEL=nomic-embed-text
EMBEDDING_DIMENSIONS=768
"@
Set-Content -Path ".env" -Value $envContent

# 4. Create docker-compose.yml
$dockerContent = @"
version: '3.8'
services:
  postgres:
    image: pgvector/pgvector:pg16
    container_name: genai_postgres
    environment:
      POSTGRES_USER: genai_user
      POSTGRES_PASSWORD: super_secret_password
      POSTGRES_DB: genai_db
    ports:
      - "5432:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U genai_user -d genai_db"]
      interval: 5s
      timeout: 5s
      retries: 5
volumes:
  pgdata:
"@
Set-Content -Path "docker-compose.yml" -Value $dockerContent

Write-Host "Project structure created. Run 'poetry install' and 'docker-compose up -d' next." -ForegroundColor Green