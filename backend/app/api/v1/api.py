from fastapi import APIRouter
from app.api.v1.endpoints import categories, products, clients, invoices, settings

api_router = APIRouter()

# Public business routes (no authentication required)
api_router.include_router(categories.router, prefix="/categories", tags=["Categories"])
api_router.include_router(products.router, prefix="/products", tags=["Products"])
api_router.include_router(clients.router, prefix="/clients", tags=["Clients"])
api_router.include_router(invoices.router, prefix="/invoices", tags=["Invoices"])
api_router.include_router(settings.router, prefix="/settings", tags=["Settings"])
