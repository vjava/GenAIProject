import re

file_path = "src/genai_platform/orchestration/graph.py"

with open(file_path, "r", encoding="utf-8") as f:
    content = f.read()

# Enhance intent routing logic for Databricks terms (catalogs, schemas, tables, cluster, etc.)
updated_content = content.replace(
    'if "databricks" in q or "volume" in q or "transaction" in q:',
    'if any(k in q for k in ["databricks", "catalog", "catalogs", "schema", "schemas", "table", "tables", "volume", "transaction"]):'
)

with open(file_path, "w", encoding="utf-8") as f:
    f.write(updated_content)

print("Super Agent Routing updated successfully for Databricks queries!")
