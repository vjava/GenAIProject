Write-Host "Generating Document Ingestion Service and Client..." -ForegroundColor Cyan

# 1. Document Ingestion Service
$ingestServiceCode = @"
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
"@
Set-Content -Path "src/genai_platform/documents/service.py" -Value $ingestServiceCode

# 2. Ingestion CLI Client
$clientIngestCode = @"
import asyncio
import os
import argparse
import structlog
from src.genai_platform.database.session import AsyncSessionLocal
from src.genai_platform.documents.service import DocumentIngestionService

logger = structlog.get_logger(__name__)

async def run_ingestion(directory: str):
    if not os.path.exists(directory):
        print(f"Directory {directory} does not exist. Run generate_pdfs first.")
        return

    pdf_files = [os.path.join(directory, f) for f in os.listdir(directory) if f.endswith(".pdf")]
    print(f"Found {len(pdf_files)} PDF files to ingest from '{directory}'...")

    async with AsyncSessionLocal() as session:
        service = DocumentIngestionService(session)
        
        for idx, file_path in enumerate(pdf_files, 1):
            try:
                doc_id = await service.ingest_pdf(file_path)
                print(f"[{idx}/{len(pdf_files)}] Successfully ingested: {os.path.basename(file_path)} (ID: {doc_id})")
            except Exception as e:
                print(f"[{idx}/{len(pdf_files)}] Failed to ingest {os.path.basename(file_path)}: {e}")

    print("\nBatch Ingestion Completed!")

def main():
    parser = argparse.ArgumentParser(description="Ingest generated PDFs into PGVector")
    parser.add_argument("--directory", type=str, default="./generated_pdfs", help="Directory containing PDFs")
    args = parser.parse_args()
    asyncio.run(run_ingestion(args.directory))

if __name__ == "__main__":
    main()
"@
Set-Content -Path "clients/ingest_pdfs.py" -Value $clientIngestCode

Write-Host "Ingestion Service and Client generated successfully!" -ForegroundColor Green