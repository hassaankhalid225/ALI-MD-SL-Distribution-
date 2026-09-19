from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings
from app.core.database import Base, engine
from app.api.v1.api import api_router

from sqlalchemy import inspect, text

# Create database tables automatically
Base.metadata.create_all(bind=engine)

def ensure_db_schema_migrated():
    """
    Safely adds missing columns to existing SQLite/SQL database tables
    without wiping or altering existing records.
    """
    with engine.connect() as conn:
        inspector = inspect(engine)
        table_names = inspector.get_table_names()

        columns_to_ensure = {
            "invoices": [
                ("section", "VARCHAR(10) DEFAULT 'A'"),
                ("section_sequence", "INTEGER DEFAULT 0"),
                ("paid_amount", "FLOAT DEFAULT 0.0"),
                ("balance_due", "FLOAT DEFAULT 0.0"),
                ("previous_balance", "FLOAT DEFAULT 0.0"),
                ("total_outstanding", "FLOAT DEFAULT 0.0"),
                ("payment_method", "VARCHAR(50) DEFAULT 'Cash'"),
            ],
            "app_settings": [
                ("invoice_section", "VARCHAR(10) DEFAULT 'A'"),
                ("section_base_year", "INTEGER DEFAULT 2026"),
                ("invoice_font_size", "FLOAT DEFAULT 8.0"),
                ("invoice_product_font_size", "FLOAT DEFAULT 11.0"),
                ("show_invoice_disclaimer", "BOOLEAN DEFAULT 1"),
                ("enable_invoice_edit_every_time", "BOOLEAN DEFAULT 0"),
            ],
            "products": [
                ("previous_quantity", "INTEGER DEFAULT 0"),
                ("new_quantity", "INTEGER DEFAULT 0"),
            ]
        }

        for table, cols in columns_to_ensure.items():
            if table in table_names:
                existing_cols = {c["name"] for c in inspector.get_columns(table)}
                for col_name, col_def in cols:
                    if col_name not in existing_cols:
                        conn.execute(text(f"ALTER TABLE {table} ADD COLUMN {col_name} {col_def}"))
        conn.commit()

try:
    ensure_db_schema_migrated()
except Exception as e:
    print(f"Database migration notice: {e}")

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
