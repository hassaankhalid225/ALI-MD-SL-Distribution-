from pydantic import BaseModel, ConfigDict
from typing import List, Optional

class CategoryBase(BaseModel):
    name: str
    description: Optional[str] = None

class CategoryCreate(CategoryBase):
    pass

class CategoryUpdate(BaseModel):
    name: Optional[str] = None
    description: Optional[str] = None

class CategoryResponse(CategoryBase):
    id: int
    sort_order: int = 0

    model_config = ConfigDict(from_attributes=True)


class OrderUpdate(BaseModel):
    """Ids in the order they are to be shown."""
    ids: List[int]
