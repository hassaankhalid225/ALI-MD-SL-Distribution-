from pydantic import BaseModel, ConfigDict
from typing import Optional

class AppSettingsBase(BaseModel):
    shop_name: str = "ALI MD SL"
    shop_contact: Optional[str] = None
    shop_address: Optional[str] = None
    shop_nif: Optional[str] = None
    shop_subtitle: Optional[str] = None
    tax_rate_percent: float = 5.0
    currency_symbol: str = "€"
    default_template: str = "classic"
    theme_mode: str = "light"
    language_code: str = "es"
    invoice_section: str = "A"
    section_base_year: int = 2026
    invoice_font_size: float = 8.0
    invoice_product_font_size: float = 11.0
    show_invoice_disclaimer: bool = True
    enable_invoice_edit_every_time: bool = False
    show_invoice_logo: bool = True

class AppSettingsUpdate(BaseModel):
    shop_name: Optional[str] = None
    shop_contact: Optional[str] = None
    shop_address: Optional[str] = None
    shop_nif: Optional[str] = None
    shop_subtitle: Optional[str] = None
    tax_rate_percent: Optional[float] = None
    currency_symbol: Optional[str] = None
    default_template: Optional[str] = None
    theme_mode: Optional[str] = None
    language_code: Optional[str] = None
    invoice_section: Optional[str] = None
    section_base_year: Optional[int] = None
    invoice_font_size: Optional[float] = None
    invoice_product_font_size: Optional[float] = None
    show_invoice_disclaimer: Optional[bool] = None
    enable_invoice_edit_every_time: Optional[bool] = None
    show_invoice_logo: Optional[bool] = None

class AppSettingsResponse(AppSettingsBase):
    id: int

    model_config = ConfigDict(from_attributes=True)

