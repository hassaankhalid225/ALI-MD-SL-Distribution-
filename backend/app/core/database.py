import logging
import os
import time
from sqlalchemy import create_engine
from sqlalchemy.engine import make_url
from sqlalchemy.orm import sessionmaker, declarative_base
from app.core.config import settings

logger = logging.getLogger(__name__)

def _pg_params(url, dbname):
    return dict(
        dbname=dbname,
        user=url.username or "postgres",
        password=url.password or "",
        host=url.host or "localhost",
        port=url.port or 5432,
        connect_timeout=5,
    )


def _create_database(url, target_db: str) -> str:
    """The server said the database does not exist: create it (or use 'postgres'
    when this user may not create databases, as before)."""
    import psycopg2
    from psycopg2.extensions import ISOLATION_LEVEL_AUTOCOMMIT

    try:
        conn = psycopg2.connect(**_pg_params(url, "postgres"))
        conn.set_isolation_level(ISOLATION_LEVEL_AUTOCOMMIT)
        cur = conn.cursor()
        logger.info("Database '%s' does not exist. Creating it...", target_db)
        cur.execute(f'CREATE DATABASE "{target_db}"')
        cur.close()
        conn.close()
        logger.info("Database '%s' created successfully.", target_db)
        return str(url)
    except Exception as e:
        logger.warning("Could not create database '%s' (%s). Using the 'postgres' database.", target_db, e)
        return str(url.set(database="postgres"))


def ensure_postgres_database(db_url: str) -> str:
    """
    Waits until the configured PostgreSQL database answers, and creates it if the
    server says it does not exist.

    It never switches to another database because the server is slow or still
    starting (for example while it restarts together with this app): the app then
    started on an empty database and every customer, product and sale seemed
    gone. If the database does not answer within DB_STARTUP_WAIT_SECONDS, the app
    stops with an error, so it is restarted instead of serving empty data.
    """
    if not (db_url.startswith("postgresql") or db_url.startswith("postgres")):
        return db_url

    import psycopg2

    url = make_url(db_url)
    target_db = url.database or "postgres"
    wait_seconds = int(os.getenv("DB_STARTUP_WAIT_SECONDS", "180"))
    deadline = time.monotonic() + wait_seconds
    attempt = 0
    while True:
        attempt += 1
        try:
            psycopg2.connect(**_pg_params(url, target_db)).close()
            if attempt > 1:
                logger.warning("Database '%s' answered after %d attempts.", target_db, attempt)
            return db_url
        except psycopg2.OperationalError as e:
            if f'database "{target_db}" does not exist' in str(e) and target_db != "postgres":
                return _create_database(url, target_db)
            if time.monotonic() >= deadline:
                raise RuntimeError(
                    f"Database '{target_db}' on {url.host} did not answer within {wait_seconds}s: {e}"
                ) from e
            logger.warning("Database '%s' is not answering yet (attempt %d): %s", target_db, attempt, e)
            time.sleep(3)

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

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

Base = declarative_base()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

