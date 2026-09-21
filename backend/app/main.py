from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings
from app.core.database import Base, engine
from app.api.v1.api import api_router

import os
from sqlalchemy import inspect, text
from alembic.config import Config
from alembic import command

def init_database():
    """
    Initializes database tables using Alembic migrations with automatic fallback.
    Prevents DuplicateTable errors if tables already exist.
    """
    try:
        backend_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        ini_path = os.path.join(backend_dir, "alembic.ini")
        
        if os.path.exists(ini_path):
            alembic_cfg = Config(ini_path)
            inspector = inspect(engine)
            existing_tables = inspector.get_table_names()
            
            # Check if database has tables but alembic_version is unstamped
            has_alembic_version = "alembic_version" in existing_tables
            version_stamped = False
            if has_alembic_version:
                with engine.connect() as conn:
                    result = conn.execute(text("SELECT version_num FROM alembic_version")).fetchall()
                    if result:
                        version_stamped = True
            
            if "app_settings" in existing_tables and not version_stamped:
                # Existing database detected, stamp head to align with current schema
                print("Existing tables detected without Alembic tracking. Stamping Alembic head...")
                command.stamp(alembic_cfg, "head")
            else:
                command.upgrade(alembic_cfg, "head")
        else:
            Base.metadata.create_all(bind=engine)
    except Exception as e:
        print(f"Database migration notice: {e}")
        try:
            Base.metadata.create_all(bind=engine)
        except Exception as inner_e:
            print(f"Fallback schema notice: {inner_e}")

init_database()

app = FastAPI(
    title=settings.PROJECT_NAME,
    openapi_url=f"{settings.API_V1_STR}/openapi.json",
    description="FastAPI Backend API with SQLAlchemy ORM for Ali POS App (Web, Windows, Mobile)"
)

# Configure CORS Middleware
if settings.BACKEND_CORS_ORIGINS:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=[str(origin) for origin in settings.BACKEND_CORS_ORIGINS],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

@app.get("/")
def root():
    return {
        "message": f"Welcome to {settings.PROJECT_NAME}",
        "docs_url": "/docs",
        "api_v1": settings.API_V1_STR
    }

@app.get("/health")
def health_check():
    return {"status": "ok", "project": settings.PROJECT_NAME}

# Include API v1 router
app.include_router(api_router, prefix=settings.API_V1_STR)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=8000, reload=True)
