from pydantic import BaseModel, ConfigDict
from typing import Optional
from app.schemas.category import CategoryResponse

class ProductBase(BaseModel):
    name: str
    price: float
    purchase_price: float = 0.0
    sku: Optional[str] = None
    company: Optional[str] = None
    category_id: Optional[int] = None
    quantity: int = 0

class ProductCreate(ProductBase):
    pass

class ProductUpdate(BaseModel):
    name: Optional[str] = None
    price: Optional[float] = None
    purchase_price: Optional[float] = None
    sku: Optional[str] = None
    company: Optional[str] = None
    category_id: Optional[int] = None
    quantity: Optional[int] = None

class ProductResponse(ProductBase):
    id: int
    previous_quantity: int
    new_quantity: int
    sort_order: int = 0
    category: Optional[CategoryResponse] = None

    model_config = ConfigDict(from_attributes=True)
