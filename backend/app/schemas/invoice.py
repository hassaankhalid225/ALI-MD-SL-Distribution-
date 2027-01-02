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
    section: str = "A"
    section_sequence: int = 0
    subtotal: float
    discount: float = 0.0
    tax: float
    total_amount: float
    paid_amount: float = 0.0
    balance_due: float = 0.0
    previous_balance: float = 0.0
    total_outstanding: float = 0.0
    payment_method: str = "Cash"
    template_style: str = "classic"
    status: str = "pending"
    ticket_number: Optional[str] = None
    client_id: Optional[int] = None

class InvoiceCreate(InvoiceBase):
    issue_date: Optional[datetime] = None
    items: List[InvoiceItemCreate]

class InvoiceUpdate(BaseModel):
    status: Optional[str] = None
    client_id: Optional[int] = None
    subtotal: Optional[float] = None
    # When given, replaces ALL line items of the invoice (used when a pending order is edited)
    items: Optional[List[InvoiceItemCreate]] = None
    ticket_number: Optional[str] = None
    template_style: Optional[str] = None
    discount: Optional[float] = None
    tax: Optional[float] = None
    total_amount: Optional[float] = None
    paid_amount: Optional[float] = None
    balance_due: Optional[float] = None
    previous_balance: Optional[float] = None
    total_outstanding: Optional[float] = None
    payment_method: Optional[str] = None
    section: Optional[str] = None
    section_sequence: Optional[int] = None

class InvoiceResponse(InvoiceBase):
    id: int
    issue_date: datetime
    ticket_date: Optional[datetime] = None
    client: Optional[ClientResponse] = None
    items: List[InvoiceItemResponse] = []

    model_config = ConfigDict(from_attributes=True)
