import asyncio
import structlog
from src.genai_platform.orchestration.graph import (
    AgentState, super_agent_node, rag_agent_node, 
    postgres_agent_node, databricks_agent_node, 
    reviewer_agent_node, response_agent_node
)

logger = structlog.get_logger()

async def run_workflow(query: str):
    print(f"\n==============================================")
    print(f"RUNNING MULTI-AGENT WORKFLOW FOR: '{query}'")
    print(f"==============================================")
    
    state: AgentState = {
        "user_query": query,
        "intent": "",
        "rag_results": [],
        "db_results": {},
        "databricks_results": {},
        "review_status": "",
        "final_answer": "",
        "sources": []
    }

    # 1. Super Agent / Routing
    state = await super_agent_node(state)
    print(f"-> Super Agent Classified Intent: {state['intent']}")

    # 2. Execute appropriate worker agent
    if state["intent"] == "POSTGRES_NEEDED":
        state = await postgres_agent_node(state)
    elif state["intent"] == "DATABRICKS_NEEDED":
        state = await databricks_agent_node(state)
    else:
        state = await rag_agent_node(state)

    # 3. Reviewer Verification
    state = await reviewer_agent_node(state)
    print(f"-> Reviewer Agent Status: {state['review_status']}")

    # 4. Response Generation
    state = await response_agent_node(state)
    
    print("\n--- FINAL STRUCTURED RESPONSE ---")
    print(state["final_answer"])
    print(f"Sources Used: {set(state['sources'])}")

if __name__ == "__main__":
    asyncio.run(run_workflow("What are the KYC requirements?"))
    asyncio.run(run_workflow("How many customer records are present?"))
    asyncio.run(run_workflow("What was yesterday's transaction volume?"))
