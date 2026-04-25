"""api/main.py — FastAPI app entry point"""
import sys
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from loguru import logger

from core.config import get_settings
from core.database import init_db, close_db
from core.embeddings import get_embedding_model
from core.llm import check_ollama_health
from api.routes import files, chat, search, folders

settings = get_settings()

logger.remove()
logger.add(sys.stdout,
           format="<green>{time:HH:mm:ss}</green> | <level>{level:<8}</level> | {message}",
           level="DEBUG" if settings.debug else "INFO", colorize=True)


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("DocVault AI (open-source) starting…")
    settings.upload_dir.mkdir(parents=True, exist_ok=True)
    await init_db()
    get_embedding_model()   # warm up embedding model

    # Check Ollama
    ollama = await check_ollama_health()
    if ollama["running"]:
        logger.info(f"Ollama ✓  models: {', '.join(ollama['models']) or 'none pulled yet'}")
    else:
        logger.warning("Ollama not detected — start it with: ollama serve")

    logger.info(f"Ready → http://{settings.app_host}:{settings.app_port}")
    yield
    await close_db()


app = FastAPI(
    title="DocVault AI (Open Source)",
    description="100% open-source RAG — Ollama + sentence-transformers + pgvector",
    version="3.0.0",
    lifespan=lifespan,
)

app.add_middleware(CORSMiddleware, allow_origins=settings.origins_list,
                   allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

app.include_router(folders.router)
app.include_router(files.router)
app.include_router(chat.router)
app.include_router(search.router)


@app.get("/api/health")
async def health():
    ollama = await check_ollama_health()
    return {
        "status":          "ok",
        "llm":             "ollama",
        "model":           settings.ollama_model,
        "ollama_running":  ollama["running"],
        "available_models": ollama["models"],
        "embedding_model": settings.embedding_model,
        "embedding_dim":   settings.embedding_dim,
    }


# Serve frontend
FRONTEND = Path(__file__).parent.parent.parent / "frontend"
if FRONTEND.exists():
    app.mount("/static", StaticFiles(directory=str(FRONTEND)), name="static")

    @app.get("/", include_in_schema=False)
    async def index():
        return FileResponse(str(FRONTEND / "index.html"))


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("api.main:app", host=settings.app_host,
                port=settings.app_port, reload=settings.debug)
