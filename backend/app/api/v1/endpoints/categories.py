from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from app.core.database import get_db
from app.schemas.category import CategoryCreate, CategoryUpdate, CategoryResponse, OrderUpdate
from app.crud import crud_category

router = APIRouter()

@router.get("/", response_model=List[CategoryResponse])
def read_categories(skip: int = 0, limit: int = 100, db: Session = Depends(get_db)):
    return crud_category.get_categories(db, skip=skip, limit=limit)

# Declared before "/{category_id}" so that "order" is not read as an id
@router.put("/order", response_model=List[CategoryResponse])
def set_category_order(order: OrderUpdate, db: Session = Depends(get_db)):
    """Saves the order of the categories in the POS bar (ids, first to last)."""
    return crud_category.set_category_order(db, ids=order.ids)

@router.get("/{category_id}", response_model=CategoryResponse)
def read_category(category_id: int, db: Session = Depends(get_db)):
    category = crud_category.get_category_by_id(db, category_id=category_id)
    if not category:
        raise HTTPException(status_code=404, detail=f"Category with ID {category_id} not found.")
    return category

@router.post("/", response_model=CategoryResponse, status_code=status.HTTP_201_CREATED)
def create_category(category_in: CategoryCreate, db: Session = Depends(get_db)):
    return crud_category.create_category(db, category_in=category_in)

@router.put("/{category_id}", response_model=CategoryResponse)
def update_category(category_id: int, category_in: CategoryUpdate, db: Session = Depends(get_db)):
    category = crud_category.update_category(db, category_id=category_id, category_in=category_in)
    if not category:
        raise HTTPException(status_code=404, detail=f"Category with ID {category_id} not found.")
    return category

@router.delete("/{category_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_category(category_id: int, db: Session = Depends(get_db)):
    success = crud_category.delete_category(db, category_id=category_id)
    if not success:
        raise HTTPException(status_code=404, detail=f"Category with ID {category_id} not found.")
    return None
