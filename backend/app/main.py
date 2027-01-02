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

def add_ticket_dates():
    """Tickets start again at T-0001 every year, counted by the day the ticket
    was given (invoices.ticket_date).

    Runs once, when an existing database gets the column: every ticket given
    so far gets its year, and the tickets of each later year are numbered
    again from T-0001, in the order they were given. Tickets were given one
    after the other, so once a ticket belongs to an order of a new year, all
    the following tickets were given in that year too (also those of older
    orders finalized then). The first year keeps its numbers.
    """
    from datetime import datetime
    from app.core.database import SessionLocal
    from app.crud.crud_invoice import _ticket_sequence
    from app.models.invoice import Invoice

    inspector = inspect(engine)
    if "invoices" not in inspector.get_table_names():
        return
    if "ticket_date" in [c["name"] for c in inspector.get_columns("invoices")]:
        return

    db = SessionLocal()
    try:
        # Column and numbers in one transaction: if anything fails, nothing is
        # kept and it runs again at the next start
        db.execute(text("ALTER TABLE invoices ADD COLUMN ticket_date TIMESTAMP"))
        tickets = [
            inv
            for inv in db.query(Invoice).filter(Invoice.ticket_number.isnot(None)).all()
            if _ticket_sequence(inv.ticket_number) is not None and inv.issue_date is not None
        ]
        tickets.sort(key=lambda inv: (_ticket_sequence(inv.ticket_number), inv.id))
        first_year = None
        year = None
        counters = {}
        for inv in tickets:
            year = inv.issue_date.year if year is None else max(year, inv.issue_date.year)
            if first_year is None:
                first_year = year
            inv.ticket_date = inv.issue_date if inv.issue_date.year == year else datetime(year, 1, 1)
            if year != first_year:
                counters[year] = counters.get(year, 0) + 1
                new_number = f"T-{counters[year]:04d}"
                print(f"Ticket {inv.ticket_number} ({inv.invoice_number}) -> {new_number} of {year}", flush=True)
                inv.ticket_number = new_number
        db.commit()
        print(f"Ticket dates added to {len(tickets)} tickets; renumbered per year: {counters}", flush=True)
    except Exception as ex:
        db.rollback()
        print(f"Ticket date migration note: {ex}", flush=True)
    finally:
        db.close()

init_database()
allow_duplicate_client_phones()
add_sort_order_columns()
add_ticket_dates()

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
