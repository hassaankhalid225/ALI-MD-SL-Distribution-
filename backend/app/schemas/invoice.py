from pydantic import BaseModel, ConfigDict
from typing import Optional, List
from datetime import datetime
from app.schemas.client import ClientResponse

class InvoiceItemBase(BaseModel):
    product_name: str
    unit_price: float
    quantity: int
    discount: float = 0.0
    total_price: float

class InvoiceItemCreate(InvoiceItemBase):
    pass

class InvoiceItemResponse(InvoiceItemBase):
    id: int
    invoice_id: int

    model_config = ConfigDict(from_attributes=True)

class InvoiceBase(BaseModel):
    invoice_number: str
    subtotal: float
    discount: float = 0.0
    tax: float
    total_amount: float
    template_style: str = "classic"
    status: str = "pending"
    ticket_number: Optional[str] = None
    client_id: Optional[int] = None

class InvoiceCreate(InvoiceBase):
    issue_date: Optional[datetime] = None
    items: List[InvoiceItemCreate]

class InvoiceUpdate(BaseModel):
    status: Optional[str] = None
    ticket_number: Optional[str] = None
    template_style: Optional[str] = None
    discount: Optional[float] = None
    tax: Optional[float] = None
    total_amount: Optional[float] = None

class InvoiceResponse(InvoiceBase):
    id: int
    issue_date: datetime
    client: Optional[ClientResponse] = None
    items: List[InvoiceItemResponse] = []

    model_config = ConfigDict(from_attributes=True)
