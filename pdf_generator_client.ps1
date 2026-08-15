Write-Host "Creating PDF Generator Client..." -ForegroundColor Cyan

$pdfGenCode = @"
import os
import random
import uuid
import argparse
from fpdf import FPDF

CATEGORIES = [
    "Banking Policies", "Customer Onboarding", "KYC Requirements", 
    "Loans & Mortgages", "Credit Card Operations", "Payment Systems", 
    "Fraud Prevention", "Risk Management", "Compliance & Governance", 
    "Account Management", "Data Engineering", "Databricks Architecture", 
    "PostgreSQL Standards", "Cloud Security", "HR Policies"
]

CONTENT_TEMPLATES = {
    "KYC Requirements": "High-value customers must present two forms of government ID, proof of address within 30 days, and undergo enhanced due diligence (EDD). Non-resident accounts require international tax registration details.",
    "Loans & Mortgages": "The maximum home loan tenure is restricted to 30 years or up to 65 years of borrower age. Interest rates are floating based on the primary benchmark plus 1.25% margin.",
    "Banking Policies": "Daily ATM withdrawal limit is capped at $5,000 for standard accounts and $25,000 for premium accounts. Wire transfers exceeding $10,000 trigger mandatory regulatory reporting.",
    "Fraud Prevention": "Transactions exhibiting anomalous velocity pattern or geo-location changes within a 1-hour window must be automatically flagged for secondary security review.",
    "Databricks Architecture": "Delta Lake tables must strictly enforce schema validation and zero-copy cloning for staging test environments.",
    "PostgreSQL Standards": "Indexes must use HNSW or IVFFlat for vector search performance with a default similarity threshold of 0.75 cosine metric."
}

class EnterprisePDF(FPDF):
    def header(self):
        self.set_font("Helvetica", "B", 12)
        self.cell(0, 10, "CONFIDENTIAL - ENTERPRISE POLICY DOCUMENT", border=False, align="C", new_x="LMARGIN", new_y="NEXT")
        self.ln(5)

    def footer(self):
        self.set_y(-15)
        self.set_font("Helvetica", "I", 8)
        self.cell(0, 10, f"Page {self.page_no()}", border=False, align="C")

def generate_pdf(doc_num: int, output_dir: str):
    category = random.choice(CATEGORIES)
    doc_id = str(uuid.uuid4())[:8]
    filename = f"{category.lower().replace(' ', '_')}_{doc_num:03d}_{doc_id}.pdf"
    file_path = os.path.join(output_dir, filename)

    pdf = EnterprisePDF()
    pdf.add_page()
    pdf.set_font("Helvetica", "B", 16)
    
    # Title
    pdf.cell(0, 10, f"{category} Reference Document #{doc_num}", new_x="LMARGIN", new_y="NEXT")
    pdf.ln(5)

    pdf.set_font("Helvetica", "", 10)
    pdf.cell(0, 8, f"Document ID: {doc_id}", new_x="LMARGIN", new_y="NEXT")
    pdf.cell(0, 8, f"Category: {category}", new_x="LMARGIN", new_y="NEXT")
    pdf.cell(0, 8, f"Document Index: {doc_num}/100", new_x="LMARGIN", new_y="NEXT")
    pdf.ln(10)

    # Core Policy Content
    pdf.set_font("Helvetica", "B", 12)
    pdf.cell(0, 10, "1. Policy Overview & Execution Guidelines", new_x="LMARGIN", new_y="NEXT")
    pdf.set_font("Helvetica", "", 10)
    
    base_text = CONTENT_TEMPLATES.get(category, "This enterprise compliance document outlines operational standards, governance mandates, and audit trails required across all regional branches.")
    pdf.multi_cell(0, 6, f"{base_text}\n\nAll operational units are required to log compliance activities in accordance with regulatory mandate Ref-{doc_id}.")
    
    pdf.ln(5)
    pdf.set_font("Helvetica", "B", 12)
    pdf.cell(0, 10, "2. Regulatory Mandate & Compliance Standards", new_x="LMARGIN", new_y="NEXT")
    pdf.set_font("Helvetica", "", 10)
    pdf.multi_cell(0, 6, f"Verification of compliance for document index {doc_num} must occur biannually. Unresolved discrepancies must be escalated within 24 hours of discovery.")

    pdf.output(file_path)
    return filename

def main():
    parser = argparse.ArgumentParser(description="Generate unique Enterprise PDFs for RAG ingestion")
    parser.add_argument("--count", type=int, default=100, help="Number of PDFs to generate")
    parser.add_argument("--output", type=str, default="./generated_pdfs", help="Target directory for output")
    args = parser.parse_args()

    os.makedirs(args.output, exist_ok=True)
    print(f"Generating {args.count} unique Enterprise PDF documents in '{args.output}'...")

    for i in range(1, args.count + 1):
        filename = generate_pdf(i, args.output)
        if i % 10 == 0 or i == args.count:
            print(f"Generated [{i}/{args.count}] -> {filename}")

    print("\nPDF Generation Completed Successfully!")

if __name__ == "__main__":
    main()
"@
Set-Content -Path "clients/generate_pdfs.py" -Value $pdfGenCode

Write-Host "PDF Generator Client generated successfully!" -ForegroundColor Green