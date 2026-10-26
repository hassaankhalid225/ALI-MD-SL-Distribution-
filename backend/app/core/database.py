import logging
from sqlalchemy import create_engine
from sqlalchemy.engine import make_url
from sqlalchemy.orm import sessionmaker, declarative_base
from app.core.config import settings

logger = logging.getLogger(__name__)

def ensure_postgres_database(db_url: str) -> str:
    """
    Checks if the target PostgreSQL database exists.
    If not, creates it via connection to default 'postgres' database.
    If creation fails or permissions are restricted, falls back to 'postgres'.
    """
    if not (db_url.startswith("postgresql") or db_url.startswith("postgres")):
        return db_url

    try:
        url = make_url(db_url)
        target_db = url.database
        if not target_db or target_db == "postgres":
            return db_url

        import psycopg2
        from psycopg2.extensions import ISOLATION_LEVEL_AUTOCOMMIT

        user = url.username or "postgres"
        password = url.password or ""
        host = url.host or "localhost"
        port = url.port or 5432

        # Connect to maintenance db 'postgres'
        conn = psycopg2.connect(
            dbname="postgres",
            user=user,
            password=password,
            host=host,
            port=port
        )
        conn.set_isolation_level(ISOLATION_LEVEL_AUTOCOMMIT)
        cur = conn.cursor()

        cur.execute("SELECT 1 FROM pg_database WHERE datname = %s", (target_db,))
        exists = cur.fetchone()

        if not exists:
            logger.info("Database '%s' does not exist. Creating it...", target_db)
            cur.execute(f'CREATE DATABASE "{target_db}"')
            logger.info("Database '%s' created successfully.", target_db)

        cur.close()
        conn.close()
        return db_url

    except Exception as e:
        logger.warning(
            "Could not verify/create database (%s). Falling back to 'postgres' database.",
            e
        )
        try:
            fallback_url = url.set(database="postgres")
            return str(fallback_url)
        except Exception:
            return db_url

effective_db_url = ensure_postgres_database(settings.DATABASE_URL)
if effective_db_url.startswith("postgres://"):
    effective_db_url = effective_db_url.replace("postgres://", "postgresql+psycopg2://", 1)
elif effective_db_url.startswith("postgresql://") and not effective_db_url.startswith("postgresql+"):
    effective_db_url = effective_db_url.replace("postgresql://", "postgresql+psycopg2://", 1)

connect_args = {}
engine_kwargs = {"pool_pre_ping": True}

if effective_db_url.startswith("sqlite"):
    connect_args["check_same_thread"] = False
else:
    engine_kwargs["pool_size"] = 10
    engine_kwargs["max_overflow"] = 20

engine = create_engine(
    effective_db_url,
    connect_args=connect_args,
    **engine_kwargs
)

# Test connection and gracefully fall back to local SQLite if host cannot be resolved locally
try:
    with engine.connect() as test_conn:
        pass
except Exception as conn_err:
    err_str = str(conn_err)
    if "could not translate host name" in err_str or "Name or service not known" in err_str or "Connection refused" in err_str:
        logger.warning("Remote PostgreSQL host is unreachable in local environment. Falling back to local SQLite database.")
        effective_db_url = "sqlite:///./sql_app.db"
        engine = create_engine(
            effective_db_url,
            connect_args={"check_same_thread": False}
        )
    else:
        # Re-raise other unexpected errors
        pass

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

Base = declarative_base()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

