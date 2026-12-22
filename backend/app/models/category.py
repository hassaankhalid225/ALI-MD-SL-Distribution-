from sqlalchemy import Column, Integer, String, Text
from sqlalchemy.orm import relationship
from app.core.database import Base

class Category(Base):
    __tablename__ = "categories"

    id = Column(Integer, primary_key=True, index=True, autoincrement=True)
    name = Column(String(255), nullable=False, index=True)
    description = Column(Text, nullable=True)
    # Place in the POS category bar (lowest first; equal values keep creation order)
    sort_order = Column(Integer, nullable=False, default=0, server_default="0")

    products = relationship("Product", back_populates="category", cascade="all, delete-orphan")
