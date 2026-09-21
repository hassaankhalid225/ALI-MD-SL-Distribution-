# Ali POS Backend API (FastAPI + SQLAlchemy)

Production-ready, highly modular FastAPI backend built with SQLAlchemy ORM for **Ali POS App**. Designed for deployment across **Web**, **Windows Desktop**, and **Mobile (Android/iOS)** applications.

---

## 🏗 Project Folder Structure

```text
backend/
├── app/
│   ├── api/
│   │   ├── v1/
│   │   │   ├── endpoints/
│   │   │   │   ├── categories.py    # Category REST Endpoints
│   │   │   │   ├── products.py      # Product REST Endpoints
│   │   │   │   ├── clients.py       # Client REST Endpoints
│   │   │   │   ├── invoices.py      # Invoice REST Endpoints
│   │   │   │   └── settings.py      # Settings REST Endpoints
│   │   │   └── api.py              # Main API V1 Router
│   ├── core/
│   │   ├── config.py                # Environment Configuration (Pydantic Settings)
│   │   └── database.py              # SQLAlchemy Engine, SessionLocal & get_db
│   ├── crud/                        # Database Operations Layer
│   │   ├── crud_category.py
│   │   ├── crud_product.py
│   │   ├── crud_client.py
│   │   ├── crud_invoice.py
│   │   └── crud_settings.py
│   ├── models/                      # SQLAlchemy ORM Data Models
│   │   ├── category.py
│   │   ├── product.py
│   │   ├── client.py
│   │   ├── invoice.py
│   │   └── settings.py
│   ├── schemas/                     # Pydantic Request / Response Schemas
│   │   ├── category.py
│   │   ├── product.py
│   │   ├── client.py
│   │   ├── invoice.py
│   │   └── settings.py
│   └── main.py                      # FastAPI Application Entrypoint & CORS Setup
├── seed.py                          # Initial Seed Data Script
├── requirements.txt                 # Python Dependencies
├── .env.example                     # Environment Variables Template
├── .env                             # Local Environment Configuration
├── Dockerfile                       # Docker Container Definition
├── docker-compose.yml               # Docker Compose Setup
└── README.md                        # Documentation
```

---

## ⚡ Quick Start (Local Setup)

### 1. Requirements
- Python 3.10+
- `pip` package manager

### 2. Virtual Environment Setup
```bash
cd backend
python -m venv venv

# Windows (PowerShell):
.\venv\Scripts\Activate.ps1

# Linux / MacOS:
source venv/bin/activate
```

### 3. Install Dependencies
```bash
pip install -r requirements.txt
```

### 4. Seed Database (Optional)
Populate initial categories, products, clients, and default application settings:
```bash
python seed.py
```

### 5. Run FastAPI Server
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Access Interactive API Documentation:
- **Swagger UI**: [http://localhost:8000/docs](http://localhost:8000/docs)
- **ReDoc**: [http://localhost:8000/redoc](http://localhost:8000/redoc)

---

## 🐳 Docker Deployment

To run the backend inside a Docker container:

```bash
docker-compose up -d --build
```

---

## 🗄 PostgreSQL Production Setup & Alembic Migrations

The backend uses **PostgreSQL** in production with **Alembic** managing database migrations and versioning.

### 1. Database Connection & Auto-Creation
In `.env`:
```env
DATABASE_URL=postgresql+psycopg2://postgres:hassh1234@localhost:5432/ali_pos_db
```
The backend automatically checks if `ali_pos_db` exists on startup and creates it if missing (or gracefully falls back to `postgres` if permissions are restricted).

### 2. Alembic Migrations
Run migrations:
```bash
# Apply migrations to latest revision
alembic upgrade head

# Create a new migration after model changes
alembic revision --autogenerate -m "Description of changes"

# Rollback one migration
alembic downgrade -1
```
Migrations are also executed programmatically on application startup.


---

## 📱 Connecting Flutter (Web, Windows, Mobile)

All API endpoints are prefixed with `/api/v1`:

- **Categories**: `GET /api/v1/categories/`, `POST /api/v1/categories/`
- **Products**: `GET /api/v1/products/`, `POST /api/v1/products/`
- **Clients**: `GET /api/v1/clients/`, `GET /api/v1/clients/search?q=query`
- **Invoices**: `GET /api/v1/invoices/`, `POST /api/v1/invoices/`, `GET /api/v1/invoices/sequence/next-ticket`
- **Settings**: `GET /api/v1/settings/`, `PUT /api/v1/settings/`
