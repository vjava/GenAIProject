import os
import hashlib
import fitz  # PyMuPDF
import structlog
from typing import List, Dict, Any
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from src.genai_platform.database.models.document import Document, DocumentChunk
from src.genai_platform.embeddings.ollama import OllamaEmbeddingProvider

logger = structlog.get_logger(__name__)

class DocumentIngestionService:
    def __init__(self, db_session: AsyncSession):
        self.db = db_session
        self.embedder = OllamaEmbeddingProvider()

    def _calculate_checksum(self, file_path: str) -> str:
        sha256_hash = hashlib.sha256()
        with open(file_path, "rb") as f:
            for byte_block in iter(lambda: f.read(4096), b""):
                sha256_hash.update(byte_block)
        return sha256_hash.hexdigest()

    def _extract_text_and_chunks(self, file_path: str, chunk_size: int = 1000, overlap: int = 200) -> List[Dict[str, Any]]:
        chunks = []
        doc = fitz.open(file_path)
        
        for page_num in range(len(doc)):
            page = doc[page_num]
            text = page.get_text()
            
            # Simple sliding window chunking
            start = 0
            while start < len(text):
                end = start + chunk_size
                chunk_text = text[start:end]
                if len(chunk_text.strip()) > 50:  # Skip tiny noise chunks
                    chunks.append({
                        "page_number": page_num + 1,
                        "content": chunk_text.strip()
                    })
                start += chunk_size - overlap
                
        return chunks

    async def ingest_pdf(self, file_path: str) -> str:
        filename = os.path.basename(file_path)
        checksum = self._calculate_checksum(file_path)

        # 1. Check for duplicates
        stmt = select(Document).where(Document.checksum == checksum)
        result = await self.db.execute(stmt)
        existing_doc = result.scalar_one_or_none()
        
        if existing_doc:
            logger.info("document_already_exists_skipped", filename=filename, id=str(existing_doc.id))
            return str(existing_doc.id)

        # 2. Create Document record
        new_doc = Document(
            filename=filename,
            checksum=checksum,
            status="PROCESSING",
            metadata_={"source": "client_upload", "path": file_path}
        )
        self.db.add(new_doc)
        await self.db.commit()
        await self.db.refresh(new_doc)

        try:
            # 3. Extract chunks
            raw_chunks = self._extract_text_and_chunks(file_path)
            
            # 4. Generate embeddings and save chunks
            for item in raw_chunks:
                embedding = await self.embedder.embed_text(item["content"])
                
                chunk = DocumentChunk(
                    document_id=new_doc.id,
                    content=item["content"],
                    page_number=item["page_number"],
                    embedding=embedding
                )
                self.db.add(chunk)

            new_doc.status = "COMPLETED"
            await self.db.commit()
            logger.info("document_ingestion_completed", filename=filename, chunks_count=len(raw_chunks))
            return str(new_doc.id)

        except Exception as e:
            new_doc.status = "FAILED"
            await self.db.commit()
            logger.error("document_ingestion_failed", filename=filename, error=str(e))
            raise
