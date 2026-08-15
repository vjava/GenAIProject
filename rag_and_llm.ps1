Write-Host "Generating RAG Retrieval and LLM Abstraction layers..." -ForegroundColor Cyan

# 1. RAG Retrieval Service
$ragServiceCode = @"
import structlog
from typing import List, Dict, Any
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, text
from src.genai_platform.embeddings.ollama import OllamaEmbeddingProvider
from src.genai_platform.config.settings import settings

logger = structlog.get_logger(__name__)

class RAGRetrievalService:
    def __init__(self, db_session: AsyncSession):
        self.db = db_session
        self.embedder = OllamaEmbeddingProvider()

    async def retrieve_relevant_chunks(self, query: str, top_k: int = None, threshold: float = None) -> List[Dict[str, Any]]:
        top_k = top_k or settings.rag.max_context_chunks
        threshold = threshold or settings.rag.similarity_threshold

        # 1. Generate query embedding
        query_embedding = await self.embedder.embed_text(query)

        # 2. Perform vector similarity search using PGVector (<=> is cosine distance, 1 - distance = similarity)
        # We query document_chunks table and join with documents to get filenames
        stmt = text("""
            SELECT 
                dc.id, 
                dc.content, 
                dc.page_number, 
                d.filename,
                1 - (dc.embedding <=> (:query_emb)::vector) AS similarity
            FROM document_chunks dc
            JOIN documents d ON dc.document_id = d.id
            WHERE 1 - (dc.embedding <=> (:query_emb)::vector) >= :threshold
            ORDER BY similarity DESC
            LIMIT :top_k;
        """)

        result = await self.db.execute(
            stmt,
            {
                "query_emb": str(query_embedding),
                "threshold": threshold,
                "top_k": top_k
            }
        )
        
        rows = result.fetchall()
        chunks = []
        for row in rows:
            chunks.append({
                "chunk_id": str(row.id),
                "content": row.content,
                "page_number": row.page_number,
                "filename": row.filename,
                "similarity": float(row.similarity)
            })

        logger.info("rag_retrieval_completed", query=query, retrieved_count=len(chunks))
        return chunks
"@
Set-Content -Path "src/genai_platform/rag/retrieval.py" -Value $ragServiceCode

# 2. Remote LLM Provider Abstraction
$llmCode = @"
import httpx
import structlog
from typing import Optional, Dict, Any
from src.genai_platform.config.settings import settings

logger = structlog.get_logger(__name__)

class RemoteLLMProvider:
    def __init__(self):
        self.base_url = settings.llm.base_url
        self.model = settings.llm.model
        self.api_key = settings.llm.api_key
        self.timeout = settings.llm.timeout

    async def generate(self, prompt: str, system_prompt: Optional[str] = None) -> str:
        # If running in mock/local mode without real external key, provide a robust fallback or hit the API
        if not self.api_key or "your_llm_api_key" in self.api_key:
            logger.warning("mock_llm_mode_active", reason="No valid LLM API key provided in .env")
            return f"[MOCK LLM GENERATION RESPONSE]\nBased on the provided enterprise data, here is the synthesized answer for your query.\nContext-driven analysis complete."

        headers = {
            "Authorization": f"Bearer {self.api_key}",
            "Content-Type": "application/json"
        }
        
        messages = []
        if system_prompt:
            messages.append({"role": "system", "content": system_prompt})
        messages.append({"role": "user", "content": prompt})

        async with httpx.AsyncClient() as client:
            try:
                response = await client.post(
                    f"{self.base_url}/chat/completions",
                    json={
                        "model": self.model,
                        "messages": messages,
                        "temperature": settings.llm.temperature,
                        "max_tokens": settings.llm.max_tokens
                    },
                    headers=headers,
                    timeout=self.timeout
                )
                response.raise_for_status()
                data = response.json()
                return data["choices"][0]["message"]["content"]
            except Exception as e:
                logger.error("remote_llm_generation_error", error=str(e))
                raise
"@
Set-Content -Path "src/genai_platform/llm/remote.py" -Value $llmCode
New-Item -ItemType File -Path "src/genai_platform/rag/__init__.py" -Force
New-Item -ItemType File -Path "src/genai_platform/llm/__init__.py" -Force

Write-Host "RAG Retrieval and LLM Provider generated successfully!" -ForegroundColor Green