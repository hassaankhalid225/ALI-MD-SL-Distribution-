from sqlalchemy import Column, Integer, String, Float, Text, DateTime
from sqlalchemy.orm import relationship
from datetime import datetime
from app.core.database import Base

class Client(Base):
    __tablename__ = "clients"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    name = Column(String(255), nullable=False, index=True)
    phone_number = Column(String(50), nullable=False, unique=True, index=True)
    street_name = Column(String(255), nullable=False, default="")
    street_number = Column(String(50), nullable=False, default="")
    postal_code = Column(String(50), nullable=False, default="")
    city = Column(String(100), nullable=False, default="")
    province = Column(String(100), nullable=False, default="")
    email = Column(String(255), nullable=True)
    cnic = Column(String(100), nullable=True)
    shop_name = Column(String(255), nullable=True)
    balance = Column(Float, nullable=False, default=0.0)
    notes = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

    invoices = relationship("Invoice", back_populates="client")
