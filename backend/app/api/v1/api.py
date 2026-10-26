from fastapi import APIRouter, Depends
from app.api.v1.endpoints import categories, products, clients, invoices, settings, auth
from app.api.v1.endpoints.auth import get_current_user

api_router = APIRouter()

# Public Auth router (login, me, init-admin)
api_router.include_router(auth.router, prefix="/auth", tags=["Authentication"])

# Protected business routes - strictly require valid JWT Bearer authentication
api_router.include_router(
    categories.router,
    prefix="/categories",
    tags=["Categories"],
    dependencies=[Depends(get_current_user)],
)
api_router.include_router(
    products.router,
    prefix="/products",
    tags=["Products"],
    dependencies=[Depends(get_current_user)],
)
api_router.include_router(
    clients.router,
    prefix="/clients",
    tags=["Clients"],
    dependencies=[Depends(get_current_user)],
)
api_router.include_router(
    invoices.router,
    prefix="/invoices",
    tags=["Invoices"],
    dependencies=[Depends(get_current_user)],
)
api_router.include_router(
    settings.router,
    prefix="/settings",
    tags=["Settings"],
    dependencies=[Depends(get_current_user)],
)

