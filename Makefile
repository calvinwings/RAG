.PHONY: help up down build logs shell psql dev pull-model ingest clean

help:
	@echo ""
	@echo "  DocVault AI (Open Source) — Commands"
	@echo "  ──────────────────────────────────────────────────────"
	@echo "  make up               Start all services (Docker)"
	@echo "  make down             Stop all services"
	@echo "  make build            Rebuild Docker images"
	@echo "  make logs             Tail backend logs"
	@echo "  make shell            Shell into backend container"
	@echo "  make psql             Connect to PostgreSQL"
	@echo "  make ollama-shell     Shell into Ollama container"
	@echo "  make pull-model M=mistral   Pull an Ollama model"
	@echo "  make models           List available Ollama models"
	@echo "  make dev              Run backend locally (no Docker)"
	@echo "  make ingest DIR=C:\\myrecords  Bulk-ingest a folder"
	@echo "  make clean            Remove containers + volumes"
	@echo ""
	@echo "  Ollama models:  llama3.2  mistral  gemma2  phi3  qwen2.5"
	@echo ""

up:
	docker compose up -d
	@echo ""
	@echo "  ✓ DocVault AI running at http://localhost:8000"
	@echo "  ✓ Ollama API at         http://localhost:11434"
	@echo ""

down:
	docker compose down

build:
	docker compose build --no-cache

logs:
	docker compose logs -f backend

logs-all:
	docker compose logs -f

shell:
	docker compose exec backend bash

psql:
	docker compose exec db psql -U docvault -d docvault

ollama-shell:
	docker compose exec ollama bash

pull-model:
	@echo "Pulling model: $(M)"
	docker compose exec ollama ollama pull $(M)

models:
	docker compose exec ollama ollama list

# Local development (no Docker — needs Ollama + PostgreSQL installed)
dev:
	cd backend && uvicorn api.main:app --reload --port 8000 --log-level debug

# Bulk-ingest a folder via the API
ingest:
	python scripts/ingest_folder.py "$(DIR)"

# Database inspection helpers
db-tables:
	docker compose exec db psql -U docvault -d docvault -c "\dt"

db-stats:
	docker compose exec db psql -U docvault -d docvault -c "\
	  SELECT 'files' AS table, COUNT(*) FROM files \
	  UNION ALL SELECT 'chunks', COUNT(*) FROM chunks \
	  UNION ALL SELECT 'chat_sessions', COUNT(*) FROM chat_sessions \
	  UNION ALL SELECT 'chat_messages', COUNT(*) FROM chat_messages;"

clean:
	docker compose down -v --remove-orphans
	find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find . -name "*.pyc" -delete 2>/dev/null || true
