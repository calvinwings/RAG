<<<<<<< HEAD
# DocVault AI — 100% Open Source RAG System

No paid APIs. No Anthropic. No OpenAI. Runs entirely on your own hardware.

## Open-Source Stack

| Layer          | Technology                          | Why                                      |
|----------------|-------------------------------------|------------------------------------------|
| LLM            | Ollama (Llama 3, Mistral, Gemma 2)  | Local LLM — free, private, offline       |
| Embeddings     | sentence-transformers (nomic-embed) | Local embedding — no API key needed      |
| Vector DB      | PostgreSQL + pgvector               | Free, production-grade vector search     |
| Backend API    | FastAPI (Python)                    | Fast async Python web framework          |
| File Parsing   | PyMuPDF, python-docx, pandas, etc.  | Open-source file parsers                 |
| Frontend       | Vanilla HTML/JS                     | Zero dependencies, works in any browser  |
| Container      | Docker + Docker Compose             | One-command startup                      |

## Architecture

```
Browser UI (port 8000)
      │
      ▼
FastAPI Backend
  ├── POST /api/folders/register  ← scan C:\myrecords
  ├── POST /api/files/upload      ← drag-drop upload
  ├── POST /api/chat/message      ← RAG (Ollama LLM)
  └── POST /api/search            ← pgvector search
      │
      ├── PostgreSQL + pgvector   ← chunks + embeddings + chat history
      ├── sentence-transformers   ← local embeddings (nomic-embed-text)
      └── Ollama                  ← local LLM (llama3, mistral, gemma2...)
```

## Quick Start — Docker (Recommended)

### Prerequisites
- Docker Desktop (https://docs.docker.com/get-docker/)
- 8GB+ RAM recommended for LLM
- Ollama installed (https://ollama.com) — runs the local LLM

### 1. Install Ollama + pull a model

```bash
# Install from https://ollama.com/download

# Pull a model (choose one):
ollama pull llama3.2          # 2GB — fast, great quality
ollama pull mistral           # 4GB — excellent reasoning
ollama pull gemma2            # 5GB — Google's open model
ollama pull phi3              # 2GB — Microsoft, very fast
ollama pull llama3.2:1b       # 1GB — lightweight, fastest
```

### 2. Start DocVault

```bash
cd docvault
cp .env.example .env
# Edit .env if needed (defaults work out of the box)

docker compose up --build
```

Open http://localhost:8000

### 3. Scan your folder

In the sidebar, enter `C:\myrecords` and click **Scan & Index Folder**.

---

## Quick Start — Local (No Docker)

### Windows
```powershell
# 1. Install Ollama: https://ollama.com/download/windows
ollama pull llama3.2

# 2. Install PostgreSQL 16: https://www.postgresql.org/download/windows/
# Then in psql:
CREATE USER docvault WITH PASSWORD 'docvault_pass';
CREATE DATABASE docvault OWNER docvault;
\c docvault
CREATE EXTENSION vector;
CREATE EXTENSION "uuid-ossp";

# 3. Python
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt

# 4. Config
copy .env.example .env

# 5. Run
cd backend
uvicorn api.main:app --reload --port 8000
```

### Linux / macOS
```bash
# 1. Install Ollama
curl -fsSL https://ollama.com/install.sh | sh
ollama pull llama3.2

# 2. PostgreSQL + pgvector
# Ubuntu:
sudo apt install postgresql-16 postgresql-16-pgvector
# macOS:
brew install postgresql pgvector

createdb docvault
psql docvault -c "CREATE EXTENSION vector; CREATE EXTENSION \"uuid-ossp\";"

# 3. Python
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt

# 4. Run
cp .env.example .env
cd backend && uvicorn api.main:app --reload --port 8000
```

---

## Configuration (.env)

```bash
# LLM — Ollama local model
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_MODEL=llama3.2          # or mistral, gemma2, phi3, etc.

# Embeddings — local sentence-transformers
EMBEDDING_MODEL=nomic-ai/nomic-embed-text-v1.5
EMBEDDING_DIM=768

# PostgreSQL
DATABASE_URL=postgresql+asyncpg://docvault:docvault_pass@localhost:5432/docvault

# Folder to scan
SCAN_FOLDER=C:\myrecords
```

## Supported File Types
PDF · DOCX · DOC · PPTX · TXT · MD · CSV · XLSX · XLS · JSON · PNG · JPG · WEBP · PY · JS · HTML · SQL · YAML and more

## PostgreSQL Tables

| Table           | Purpose                                         |
|-----------------|-------------------------------------------------|
| `scan_folders`  | Registered folder paths + scan stats            |
| `files`         | Every indexed file — path, hash, type, status   |
| `chunks`        | Text chunks with `vector(768)` embeddings       |
| `chat_sessions` | Chat sessions                                   |
| `chat_messages` | Full history with source citations              |
=======
# RAG
AI LLM
>>>>>>> 04a31c0c3d51ac5ac2bb3170f604ee4c25fc51e7
