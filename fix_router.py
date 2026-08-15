import re

file_path = "src/genai_platform/orchestration/graph.py"

with open(file_path, "r", encoding="utf-8") as f:
    content = f.read()

# Python script to inject a robust intent classification function
router_fix = """
async def super_agent_node(state: AgentState) -> AgentState:
    query = state["user_query"].lower()
    
    # 1. Databricks Intent Rules
    databricks_keywords = ["databricks", "catalog", "catalogs", "transaction volume", "databricks url", "workspace url"]
    if any(k in query for k in databricks_keywords):
        state["intent"] = "DATABRICKS_NEEDED"
        return state

    # 2. Postgres Intent Rules
    postgres_keywords = ["postgres", "postgresql", "customer record", "customer records", "table count", "db count"]
    if any(k in query for k in postgres_keywords):
        state["intent"] = "POSTGRES_NEEDED"
        return state

    # 3. Default to RAG for Policy / Document queries
    state["intent"] = "RAG_NEEDED"
    return state
"""

# Replace the existing super_agent_node definition using standard string replacement
pattern = r"async def super_agent_node\(state: AgentState\) -> AgentState:.*?(?=async def|\Z)"
import re
new_content = re.sub(pattern, router_fix.strip() + "\n\n", content, flags=re.DOTALL)

with open(file_path, "w", encoding="utf-8") as f:
    f.write(new_content)

print("Super Agent Router updated with strict routing boundaries!")
