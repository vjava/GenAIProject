Write-Host "Creating FastAPI Backend Service..." -ForegroundColor Cyan

$apiCode = @"
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import structlog
from src.genai_platform.orchestration.graph import (
    AgentState, super_agent_node, rag_agent_node, 
    postgres_agent_node, databricks_agent_node, 
    reviewer_agent_node, response_agent_node
)

logger = structlog.get_logger(__name__)

app = FastAPI(title="Enterprise GenAI Platform API", version="1.0.0")

# Enable CORS for React Frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

class QueryRequest(BaseModel):
    query: str

class QueryResponse(BaseModel):
    query: str
    intent: str
    answer: str
    sources: list[str]

@app.post("/api/v1/chat", response_model=QueryResponse)
async def chat_endpoint(request: QueryRequest):
    try:
        state: AgentState = {
            "user_query": request.query,
            "intent": "",
            "rag_results": [],
            "db_results": {},
            "databricks_results": {},
            "review_status": "",
            "final_answer": "",
            "sources": []
        }

        # Run Multi-Agent Graph Steps
        state = await super_agent_node(state)
        
        if state["intent"] == "POSTGRES_NEEDED":
            state = await postgres_agent_node(state)
        elif state["intent"] == "DATABRICKS_NEEDED":
            state = await databricks_agent_node(state)
        else:
            state = await rag_agent_node(state)

        state = await reviewer_agent_node(state)
        state = await response_agent_node(state)

        return QueryResponse(
            query=request.query,
            intent=state["intent"],
            answer=state["final_answer"],
            sources=list(set(state["sources"]))
        )
    except Exception as e:
        logger.error("api_chat_error", error=str(e))
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/health")
async def health_check():
    return {"status": "UP", "platform": "Enterprise GenAI Platform"}
"@

New-Item -ItemType Directory -Force -Path "src/genai_platform/api" | Out-Null
Set-Content -Path "src/genai_platform/api/main.py" -Value $apiCode
New-Item -ItemType File -Path "src/genai_platform/api/__init__.py" -Force
Write-Host "FastAPI Backend created successfully!" -ForegroundColor Green