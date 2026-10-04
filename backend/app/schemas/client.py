from pydantic import BaseModel, ConfigDict
from typing import Optional
from datetime import datetime

class ClientBase(BaseModel):
    name: str
    phone_number: str = ""
    street_name: str = ""
    street_number: str = ""
    postal_code: str = ""
    city: str = ""
    province: str = ""
    email: Optional[str] = None
    cnic: Optional[str] = None
    shop_name: Optional[str] = None
    balance: float = 0.0
    notes: Optional[str] = None

class ClientCreate(ClientBase):
    pass

class ClientUpdate(BaseModel):
    name: Optional[str] = None
    phone_number: Optional[str] = None
    street_name: Optional[str] = None
    street_number: Optional[str] = None
    postal_code: Optional[str] = None
    city: Optional[str] = None
    province: Optional[str] = None
    email: Optional[str] = None
    cnic: Optional[str] = None
    shop_name: Optional[str] = None
    balance: Optional[float] = None
    notes: Optional[str] = None

class ClientResponse(ClientBase):
    id: int
    created_at: datetime
    full_address: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)
