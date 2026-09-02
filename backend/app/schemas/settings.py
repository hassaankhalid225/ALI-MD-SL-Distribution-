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

class AppSettingsResponse(AppSettingsBase):
    id: int

    model_config = ConfigDict(from_attributes=True)
