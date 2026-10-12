from sqlalchemy import Column, Integer, String, Float, Boolean
from app.core.database import Base

class AppSettingsModel(Base):
    __tablename__ = "app_settings"

    id = Column(Integer, primary_key=True, default=1)
    shop_name = Column(String(255), nullable=False, default="ALI MD SL")
    shop_contact = Column(String(255), nullable=True)
    shop_address = Column(String(255), nullable=True)
    shop_nif = Column(String(100), nullable=True)
    shop_subtitle = Column(String(255), nullable=True)
    tax_rate_percent = Column(Float, nullable=False, default=5.0)
    currency_symbol = Column(String(10), nullable=False, default="€")
    default_template = Column(String(50), nullable=False, default="classic")
    theme_mode = Column(String(50), nullable=False, default="light")
    language_code = Column(String(10), nullable=False, default="es")
    invoice_section = Column(String(10), nullable=False, default="A")
    section_base_year = Column(Integer, nullable=False, default=2026)
    invoice_font_size = Column(Float, nullable=False, default=8.0)
    invoice_product_font_size = Column(Float, nullable=False, default=11.0)
    show_invoice_disclaimer = Column(Boolean, nullable=False, default=True)
    enable_invoice_edit_every_time = Column(Boolean, nullable=False, default=False)
    show_invoice_logo = Column(Boolean, nullable=False, default=True)

