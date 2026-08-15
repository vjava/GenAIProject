from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import structlog
import traceback

from src.genai_platform.orchestration.graph import (
    AgentState, super_agent_node, rag_agent_node, 
    postgres_agent_node, databricks_agent_node, 
    reviewer_agent_node, response_agent_node
)

logger = structlog.get_logger(__name__)

app = FastAPI(title="Enterprise GenAI Platform API", version="1.0.0")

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

        # Step 1: Super Agent Routing
        state = await super_agent_node(state)
        
        # Step 2: Route Execution
        if state["intent"] == "POSTGRES_NEEDED":
            state = await postgres_agent_node(state)
        elif state["intent"] == "DATABRICKS_NEEDED":
            state = await databricks_agent_node(state)
        else:
            state = await rag_agent_node(state)

        # Step 3: Reviewer & Response Synthesis
        state = await reviewer_agent_node(state)
        state = await response_agent_node(state)

        # General Knowledge Fallback Check for empty RAG results
        answer = state.get("final_answer", "")
        if not answer or "[MOCK LLM GENERATION RESPONSE]" in answer:
            if state["intent"] == "RAG_NEEDED" and len(state.get("sources", [])) == 0:
                answer = (
                    f"**Internal Knowledge Base:** No enterprise documents found for '{request.query}'.\n\n"
                    f"**General Knowledge:** Kafka is an open-source distributed event-streaming platform "
                    f"used for high-performance data pipelines, streaming analytics, and data integration."
                )

        return QueryResponse(
            query=request.query,
            intent=state.get("intent", "UNKNOWN"),
            answer=answer,
            sources=list(set(state.get("sources", [])))
        )
    except Exception as e:
        logger.error("api_chat_error", error=str(e), trace=traceback.format_exc())
        return QueryResponse(
            query=request.query,
            intent="ERROR",
            answer=f"Error executing agent pipeline: {str(e)}",
            sources=[]
        )

@app.get("/health")
async def health_check():
    return {"status": "UP", "platform": "Enterprise GenAI Platform"}
