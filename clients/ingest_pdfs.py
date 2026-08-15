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
