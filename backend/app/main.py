from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings
from app.core.database import Base, engine
from app.api.v1.api import api_router
import app.models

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
                print("Existing tables detected without Alembic tracking. Stamping Alembic head...", flush=True)
                command.stamp(alembic_cfg, "head")
            else:
                command.upgrade(alembic_cfg, "head")

            # Ensure all columns exist in app_settings
            try:
                app_settings_cols = [c["name"] for c in inspector.get_columns("app_settings")] if "app_settings" in existing_tables else []
                for col_name, col_type in [
                    ("invoice_section", "VARCHAR(10) DEFAULT 'A'"),
                    ("section_base_year", "INTEGER DEFAULT 2026"),
                    ("invoice_font_size", "FLOAT DEFAULT 9.0"),
                    ("invoice_product_font_size", "FLOAT DEFAULT 10.0"),
                    ("show_invoice_disclaimer", "BOOLEAN DEFAULT 1"),
                    ("enable_invoice_edit_every_time", "BOOLEAN DEFAULT 0"),
                    ("show_invoice_logo", "BOOLEAN DEFAULT 1"),
                ]:
                    if col_name not in app_settings_cols:
                        try:
                            with engine.connect() as conn:
                                conn.execute(text(f"ALTER TABLE app_settings ADD COLUMN {col_name} {col_type}"))
                                conn.commit()
                        except Exception as ex:
                            print(f"Column migration note ({col_name}): {ex}", flush=True)
            except Exception as e:
                print(f"App settings inspection note: {e}", flush=True)

            # Ensure all columns exist in invoices
            try:
                invoice_cols = [c["name"] for c in inspector.get_columns("invoices")] if "invoices" in existing_tables else []
                for col_name, col_type in [
                    ("section", "VARCHAR(10) DEFAULT 'A'"),
                    ("section_sequence", "INTEGER DEFAULT 0"),
                    ("subtotal", "FLOAT DEFAULT 0.0"),
                    ("discount", "FLOAT DEFAULT 0.0"),
                    ("tax", "FLOAT DEFAULT 0.0"),
                    ("total_amount", "FLOAT DEFAULT 0.0"),
                    ("paid_amount", "FLOAT DEFAULT 0.0"),
                    ("balance_due", "FLOAT DEFAULT 0.0"),
                    ("previous_balance", "FLOAT DEFAULT 0.0"),
                    ("total_outstanding", "FLOAT DEFAULT 0.0"),
                    ("payment_method", "VARCHAR(50) DEFAULT 'Cash'"),
                    ("template_style", "VARCHAR(50) DEFAULT 'classic'"),
                    ("status", "VARCHAR(50) DEFAULT 'pending'"),
                    ("ticket_number", "VARCHAR(100)"),
                    ("client_id", "INTEGER"),
                ]:
                    if col_name not in invoice_cols:
                        try:
                            with engine.connect() as conn:
                                conn.execute(text(f"ALTER TABLE invoices ADD COLUMN {col_name} {col_type}"))
                                conn.commit()
                        except Exception as ex:
                            print(f"Column migration note (invoices.{col_name}): {ex}", flush=True)
            except Exception as e:
                print(f"Invoices inspection error: {e}", flush=True)

            Base.metadata.create_all(bind=engine)
            print("Database initialization and schema validation completed successfully.", flush=True)
        else:
            Base.metadata.create_all(bind=engine)
            inspector = inspect(engine)
            existing_tables = inspector.get_table_names()
            app_settings_cols = [c["name"] for c in inspector.get_columns("app_settings")] if "app_settings" in existing_tables else []
            for col_name, col_type in [
                ("invoice_section", "VARCHAR(10) DEFAULT 'A'"),
                ("section_base_year", "INTEGER DEFAULT 2026"),
                ("invoice_font_size", "FLOAT DEFAULT 9.0"),
                ("invoice_product_font_size", "FLOAT DEFAULT 10.0"),
                ("show_invoice_disclaimer", "BOOLEAN DEFAULT 1"),
                ("enable_invoice_edit_every_time", "BOOLEAN DEFAULT 0"),
                ("show_invoice_logo", "BOOLEAN DEFAULT 1"),
            ]:
                if col_name not in app_settings_cols:
                    try:
                        with engine.connect() as conn:
                            conn.execute(text(f"ALTER TABLE app_settings ADD COLUMN {col_name} {col_type}"))
                            conn.commit()
                    except Exception:
                        pass
            invoice_cols = [c["name"] for c in inspector.get_columns("invoices")] if "invoices" in existing_tables else []
            for col_name, col_type in [
                ("section", "VARCHAR(10) DEFAULT 'A'"),
                ("section_sequence", "INTEGER DEFAULT 0"),
                ("subtotal", "FLOAT DEFAULT 0.0"),
                ("discount", "FLOAT DEFAULT 0.0"),
                ("tax", "FLOAT DEFAULT 0.0"),
                ("total_amount", "FLOAT DEFAULT 0.0"),
                ("paid_amount", "FLOAT DEFAULT 0.0"),
                ("balance_due", "FLOAT DEFAULT 0.0"),
                ("previous_balance", "FLOAT DEFAULT 0.0"),
                ("total_outstanding", "FLOAT DEFAULT 0.0"),
                ("payment_method", "VARCHAR(50) DEFAULT 'Cash'"),
                ("template_style", "VARCHAR(50) DEFAULT 'classic'"),
                ("status", "VARCHAR(50) DEFAULT 'pending'"),
                ("ticket_number", "VARCHAR(100)"),
                ("client_id", "INTEGER"),
            ]:
                if col_name not in invoice_cols:
                    try:
                        with engine.connect() as conn:
                            conn.execute(text(f"ALTER TABLE invoices ADD COLUMN {col_name} {col_type}"))
                            conn.commit()
                    except Exception:
                        pass
            print("Database tables initialized via SQLAlchemy Base metadata.", flush=True)
    except Exception as e:
        print(f"Database migration notice: {e}", flush=True)
        try:
            Base.metadata.create_all(bind=engine)
        except Exception as inner_e:
            print(f"Fallback schema notice: {inner_e}", flush=True)

def allow_duplicate_client_phones():
    """
    Several customers (e.g. different shops of the same owner) may share a phone number.
    The initial Alembic migration created a UNIQUE index on clients.phone_number, so replace it
    with a normal index and make the column optional. Each statement runs on its own so that
    statements not supported by the current database (e.g. SQLite) are simply skipped.
    """
    for stmt in [
        "DROP INDEX IF EXISTS ix_clients_phone_number",
        "ALTER TABLE clients DROP CONSTRAINT IF EXISTS clients_phone_number_key",
        "CREATE INDEX IF NOT EXISTS ix_clients_phone_number ON clients (phone_number)",
        "ALTER TABLE clients ALTER COLUMN phone_number DROP NOT NULL",
    ]:
        try:
            with engine.connect() as conn:
                conn.execute(text(stmt))
                conn.commit()
        except Exception as ex:
            print(f"Index migration note ({stmt}): {ex}", flush=True)

def add_sort_order_columns():
    """Existing databases get the sort_order column of categories and products (0 = creation order)."""
    try:
        inspector = inspect(engine)
        for table in ("categories", "products"):
            if table not in inspector.get_table_names():
                continue
            columns = [c["name"] for c in inspector.get_columns(table)]
            if "sort_order" not in columns:
                with engine.connect() as conn:
                    conn.execute(text(f"ALTER TABLE {table} ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0"))
                    conn.commit()
                print(f"Added {table}.sort_order", flush=True)
    except Exception as ex:
        print(f"Column migration note (sort_order): {ex}", flush=True)

init_database()
allow_duplicate_client_phones()
add_sort_order_columns()

# Ensure uvicorn and app loggers remain at INFO level
import logging
logging.getLogger("uvicorn").setLevel(logging.INFO)
logging.getLogger("uvicorn.error").setLevel(logging.INFO)
logging.getLogger("uvicorn.access").setLevel(logging.INFO)
logging.getLogger().setLevel(logging.INFO)

app = FastAPI(
    title=settings.PROJECT_NAME,
    openapi_url=f"{settings.API_V1_STR}/openapi.json",
    description="FastAPI Backend API with SQLAlchemy ORM for Ali POS App (Web, Windows, Mobile)"
)

@app.on_event("startup")
def startup_event():
    print("=" * 60, flush=True)
    print(f">> {settings.PROJECT_NAME} is UP and RUNNING successfully!", flush=True)
    print(f">> Health endpoint: /health", flush=True)
    print(f">> OpenAPI docs: /docs", flush=True)
    print(f">> API base path: {settings.API_V1_STR}", flush=True)
    print("=" * 60, flush=True)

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
