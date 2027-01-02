from sqlalchemy import Column, Integer, String, Float, DateTime, ForeignKey
from sqlalchemy.orm import relationship
from datetime import datetime
from app.core.database import Base

class Invoice(Base):
    __tablename__ = "invoices"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    invoice_number = Column(String(100), nullable=False, unique=True, index=True)
    section = Column(String(10), nullable=False, default="A", index=True)
    section_sequence = Column(Integer, nullable=False, default=0)
    issue_date = Column(DateTime, default=datetime.utcnow, nullable=False)
    subtotal = Column(Float, nullable=False, default=0.0)
    discount = Column(Float, nullable=False, default=0.0)
    tax = Column(Float, nullable=False, default=0.0)
    total_amount = Column(Float, nullable=False, default=0.0)
    paid_amount = Column(Float, nullable=False, default=0.0)
    balance_due = Column(Float, nullable=False, default=0.0)
    previous_balance = Column(Float, nullable=False, default=0.0)
    total_outstanding = Column(Float, nullable=False, default=0.0)
    payment_method = Column(String(50), nullable=False, default="Cash")
    template_style = Column(String(50), nullable=False, default="classic")
    status = Column(String(50), nullable=False, default="pending")
    ticket_number = Column(String(100), nullable=True, index=True)
    # When the ticket was given (the order was finalized), in shop time. Ticket
    # numbers start again at T-0001 every year of this date.
    ticket_date = Column(DateTime, nullable=True)
    client_id = Column(Integer, ForeignKey("clients.id", ondelete="SET NULL"), nullable=True)

    client = relationship("Client", back_populates="invoices")
    # In the order the products were added to the sale (PostgreSQL returns rows
    # in any order unless asked)
    items = relationship(
        "InvoiceItem", back_populates="invoice", cascade="all, delete-orphan", order_by="InvoiceItem.id"
    )

class InvoiceItem(Base):
    __tablename__ = "invoice_items"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    invoice_id = Column(Integer, ForeignKey("invoices.id", ondelete="CASCADE"), nullable=False)
    product_name = Column(String(255), nullable=False)
    unit_price = Column(Float, nullable=False, default=0.0)
    quantity = Column(Integer, nullable=False, default=1)
    discount = Column(Float, nullable=False, default=0.0)
    total_price = Column(Float, nullable=False, default=0.0)

    invoice = relationship("Invoice", back_populates="items")
