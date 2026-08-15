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
