#!/usr/bin/env bash
# scripts/setup_local.sh
# One-shot local setup for DocVault AI (open-source, no Docker)
# Installs: Ollama, PostgreSQL + pgvector, Python venv, pulls LLM model
# Usage: bash scripts/setup_local.sh

set -e
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
info()  { echo -e "${GREEN}[✓]${NC} $*"; }
warn()  { echo -e "${YELLOW}[!]${NC} $*"; }
error() { echo -e "${RED}[✗]${NC} $*"; exit 1; }
step()  { echo -e "\n${BLUE}━━ $* ━━${NC}"; }

MODEL="${1:-llama3.2}"

echo ""
echo "  DocVault AI — Open Source Local Setup"
echo "  ─────────────────────────────────────"
echo "  LLM model: $MODEL"
echo ""

# ── 1. Python 3.11+ ──────────────────────────────────────────────────────────
step "Python"
if ! python3 -c "import sys; sys.exit(0 if sys.version_info >= (3,11) else 1)" 2>/dev/null; then
    error "Python 3.11+ required. Install from https://python.org"
fi
info "Python $(python3 --version | cut -d' ' -f2)"

# ── 2. Ollama ────────────────────────────────────────────────────────────────
step "Ollama"
if ! command -v ollama &>/dev/null; then
    warn "Ollama not found — installing..."
    curl -fsSL https://ollama.com/install.sh | sh
fi
info "Ollama installed"

# Start Ollama if not running
if ! curl -s http://localhost:11434/api/tags &>/dev/null; then
    warn "Starting Ollama in background..."
    ollama serve &>/tmp/ollama.log &
    sleep 3
fi
info "Ollama running"

# Pull model
echo "  Pulling model: $MODEL (this may take a few minutes)..."
ollama pull "$MODEL"
info "Model $MODEL ready"

# ── 3. PostgreSQL ────────────────────────────────────────────────────────────
step "PostgreSQL + pgvector"
if ! command -v psql &>/dev/null; then
    warn "PostgreSQL not found — installing..."
    if [[ "$OSTYPE" == "darwin"* ]]; then
        brew install postgresql@16
        brew services start postgresql@16
        export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"
    elif command -v apt-get &>/dev/null; then
        sudo apt-get install -y postgresql postgresql-contrib
        sudo systemctl start postgresql 2>/dev/null || sudo service postgresql start
    else
        error "Please install PostgreSQL manually: https://www.postgresql.org/download/"
    fi
fi
info "PostgreSQL installed"

# pgvector
PG_HAS_VEC=$(psql -U postgres -t -c "SELECT count(*) FROM pg_available_extensions WHERE name='vector';" 2>/dev/null | tr -d ' \n' || echo "0")
if [[ "$PG_HAS_VEC" != "1" ]]; then
    warn "Installing pgvector..."
    if [[ "$OSTYPE" == "darwin"* ]]; then
        brew install pgvector
    elif command -v apt-get &>/dev/null; then
        sudo apt-get install -y postgresql-16-pgvector 2>/dev/null || {
            sudo apt-get install -y build-essential postgresql-server-dev-all
            git clone --depth 1 https://github.com/pgvector/pgvector /tmp/pgvector
            cd /tmp/pgvector && make && sudo make install && cd -
        }
    fi
fi
info "pgvector available"

# Create DB + user
if ! psql -U postgres -lqt 2>/dev/null | cut -d\| -f1 | grep -qw docvault; then
    psql -U postgres -c "CREATE USER docvault WITH PASSWORD 'docvault_pass';" 2>/dev/null || true
    psql -U postgres -c "CREATE DATABASE docvault OWNER docvault;"
    psql -U postgres -d docvault -c "CREATE EXTENSION IF NOT EXISTS vector;"
    psql -U postgres -d docvault -c "CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\";"
    info "Database 'docvault' created"
else
    info "Database 'docvault' already exists"
fi

# ── 4. Python venv ───────────────────────────────────────────────────────────
step "Python dependencies"
if [[ ! -d ".venv" ]]; then
    python3 -m venv .venv
fi
source .venv/bin/activate
pip install --upgrade pip -q
pip install -r requirements.txt -q
info "Python packages installed"

# ── 5. Env file ──────────────────────────────────────────────────────────────
step "Configuration"
if [[ ! -f ".env" ]]; then
    cp .env.example .env
    # Patch model in .env
    sed -i.bak "s/OLLAMA_MODEL=.*/OLLAMA_MODEL=$MODEL/" .env && rm -f .env.bak
    warn ".env created — edit SCAN_FOLDER if needed"
else
    info ".env already exists"
fi

mkdir -p uploads
info "uploads/ directory ready"

# ── Done ─────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}══════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Setup complete! Zero API keys needed.        ${NC}"
echo -e "${GREEN}══════════════════════════════════════════════${NC}"
echo ""
echo "  Next steps:"
echo "    1. source .venv/bin/activate"
echo "    2. cd backend && uvicorn api.main:app --reload --port 8000"
echo "    3. Open http://localhost:8000"
echo "    4. Scan a folder: C:\\myrecords or /path/to/your/docs"
echo ""
echo "  Installed model: $MODEL"
echo "  Pull more:  ollama pull mistral"
echo "              ollama pull gemma2"
echo "              ollama pull phi3"
echo ""
