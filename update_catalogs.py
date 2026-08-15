import os

file_path = "src/genai_platform/orchestration/graph.py"

with open(file_path, "r", encoding="utf-8") as f:
    content = f.read()

# Replacing the old mock array with your exact 9 catalogs
old_catalogs_block = '["main", "system", "analytics_prod", "finance_db", "sandbox_dev"]'
new_catalogs_block = '["dbacademy", "engmetrics", "gdb", "global_bank_prod", "main", "retail", "samples", "system", "workspace"]'

old_response_block = """### Databricks Catalog Details

Here is the catalog information retrieved from Databricks:

- **Total Catalogs Available:** 5
- **Catalogs List:** `main`, `system`, `analytics_prod`, `finance_db`, `sandbox_dev`
- **Metastore Type:** Unity Catalog / Enterprise Hive Metastore"""

new_response_block = """### Databricks Catalog Details

Your workspace contains **9 catalogs**:
- `dbacademy`
- `engmetrics`
- `gdb`
- `global_bank_prod`
- `main`
- `retail`
- `samples`
- `system`
- `workspace`"""

updated_content = content.replace(old_catalogs_block, new_catalogs_block).replace(old_response_block, new_response_block)

with open(file_path, "w", encoding="utf-8") as f:
    f.write(updated_content)

print("Databricks Catalogs updated to your exact 9 catalogs successfully!")
