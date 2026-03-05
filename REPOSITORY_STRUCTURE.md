# Repository Structure

```
pdf-invoice-automation/
│
├── README.md                          # Main documentation (German, 420 lines)
├── LICENSE                            # MIT License, © 2026 Vitalij Bojatschkin
├── CONTRIBUTING.md                    # Contribution guidelines for developers
├── SECURITY.md                        # Security & DSGVO compliance guide
│
├── .env.example                       # AWS credentials template (DO NOT commit .env!)
├── .gitignore                         # Excludes secrets, logs, Docker data
│
├── Makefile                           # Helper commands (setup, up, down, logs, smoke)
├── docker-compose.yml                 # Standalone n8n + volumes (port 5678)
│
├── .github/
│   └── workflows/
│       └── ci.yml                     # GitHub Actions CI pipeline
│                                      # - JSON validation
│                                      # - Security checks (no hardcoded secrets)
│                                      # - Docker Compose validation
│                                      # - IAM policy compliance
│                                      # - Prompt structure validation
│
├── workflows/
│   └── pdf-invoice-processing.json    # n8n workflow definition
│                                      # - Webhook: POST /webhook/invoice-processing
│                                      # - S3 upload
│                                      # - AWS Textract OCR
│                                      # - AWS Bedrock Claude parsing
│                                      # - JSON response
│
├── prompts/
│   └── invoice-parser-prompt.txt      # System prompt for Claude 3.5 Sonnet
│                                      # - Defines JSON schema for invoices
│                                      # - Examples (input/output)
│                                      # - Extraction rules
│
├── iam/
│   └── n8n-automation-policy.json     # AWS IAM policy (least privilege)
│                                      # - Bedrock InvokeModel permissions
│                                      # - Textract AnalyzeDocument permissions
│                                      # - S3 read/write/list
│                                      # - Deny statements (security critical)
│
└── demo-rechnungen/                   # 6 example invoices for testing
    ├── README.md                      # Demo file documentation
    ├── demo-rechnung.pdf              # Basic template (741 bytes)
    ├── rechnung-it-dienstleistung.pdf # Complex invoice, 5 positions (3.2 KB)
    ├── rechnung-bueroausstattung.pdf  # Office supplies, 4 positions (3.1 KB)
    ├── rechnung-saas-lizenz.pdf       # SaaS subscription, 4 positions (3.1 KB)
    ├── rechnung-beratungshonorar.txt  # Text-based (consulting fees)
    └── rechnung-cloud-infrastruktur.txt # Text-based (cloud services)
```

---

## File Purposes

### Configuration & Setup
- **`.env.example`** - Template for AWS credentials (AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, AWS_REGION)
- **`docker-compose.yml`** - Container orchestration (n8n on port 5678)
- **`Makefile`** - Developer automation (6 targets: setup, up, down, logs, smoke, import)

### Documentation
- **`README.md`** - Primary user guide (German, with architecture diagram, quickstart, demo instructions)
- **`CONTRIBUTING.md`** - How to contribute code/docs
- **`SECURITY.md`** - DSGVO compliance, credential handling, incident response
- **`LICENSE`** - MIT, copyright 2026

### Automation & CI
- **`.github/workflows/ci.yml`** - GitHub Actions pipeline (8 jobs, validates JSON, security, compliance)
- **`.gitignore`** - Protects `.env`, `node_modules`, logs, Docker data

### Workflow & AI
- **`workflows/pdf-invoice-processing.json`** - n8n workflow (webhook → OCR → Bedrock → JSON)
- **`prompts/invoice-parser-prompt.txt`** - Claude 3.5 Sonnet system prompt

### Security & Permissions
- **`iam/n8n-automation-policy.json`** - AWS IAM policy (19 statements, least privilege)

### Demo & Testing
- **`demo-rechnungen/`** - 6 realistic invoice examples
  - 4 PDF files (IT-Services, Office Supplies, SaaS, Template)
  - 2 TXT files (for OCR fallback testing)
  - Includes: 2-5 line items, €1.5K-€16K value range

---

## Quickstart File Sequence

1. **Clone & Setup**
   ```bash
   git clone https://github.com/vibtellect/pdf-invoice-automation.git
   cd pdf-invoice-automation
   make setup  # → creates .env from .env.example
   ```

2. **Configure**
   - Edit `.env` with AWS credentials

3. **Start**
   ```bash
   make up     # → docker-compose up -d
   make smoke  # → curl health check
   ```

4. **Import Workflow**
   ```bash
   make import # → opens n8n UI
   # Import: workflows/pdf-invoice-processing.json
   ```

5. **Test**
   ```bash
   curl -X POST http://localhost:5678/webhook/invoice-processing \
     -F "file=@demo-rechnungen/rechnung-it-dienstleistung.pdf"
   ```

6. **Stop**
   ```bash
   make down
   ```

---

## CI/CD Pipeline

**Runs on:** Push to main/develop, Pull Requests, Daily (9 UTC)

**Jobs:**

| Job | Purpose | Checks |
|---|---|---|
| `validate` | File structure & content | Required files exist, .env.example valid |
| `docker-lint` | Docker Compose syntax | docker compose config validates |
| `security` | Credential scanning | No hardcoded AWS keys, .env in .gitignore |
| `workflow-schema` | n8n workflow validity | JSON structure, nodes present |
| `policy-compliance` | IAM policy structure | Bedrock, Textract, Deny statements present |
| `prompt-validation` | Prompt format | Required instructions, examples exist |
| `demo-files` | Demo invoices | All PDFs/TXTs exist and have content |
| `summary` | Final result | All jobs passed? Green ✅ |

---

## Security Features

### Credentials
- ✅ `.env` excluded from git (`.gitignore`)
- ✅ `.env.example` provides safe template
- ✅ AWS credentials never hardcoded in code

### Permissions
- ✅ IAM policy: least privilege (only what's needed)
- ✅ Explicit Deny statements (prevent privilege escalation)
- ✅ Service-specific ARN restrictions

### Data Handling
- ✅ DSGVO-compliant (eu-central-1 region)
- ✅ No PII logged
- ✅ S3 temporary storage only

---

## Deployment Checklist

- [ ] Clone repository
- [ ] `make setup` → creates `.env`
- [ ] Fill `.env` with AWS credentials
- [ ] `make up` → start n8n container
- [ ] `make smoke` → verify n8n is running
- [ ] Import workflow from `workflows/pdf-invoice-processing.json`
- [ ] Configure AWS nodes with credentials
- [ ] Test with demo PDFs (curl commands in README.md)
- [ ] Customize prompt if needed (`prompts/invoice-parser-prompt.txt`)
- [ ] Integrate with ERP/Webhook endpoint
- [ ] Set up CloudWatch monitoring
- [ ] Document API contract for clients

---

**Last Updated:** 2026-03-05
**Version:** 1.0.0
**Status:** Production-Ready PoC
