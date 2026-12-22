from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from app.core.database import get_db
from app.schemas.category import OrderUpdate
from app.schemas.product import ProductCreate, ProductUpdate, ProductResponse
from app.crud import crud_product

router = APIRouter()

@router.get("/", response_model=List[ProductResponse])
def read_products(
    category_id: Optional[int] = Query(None, description="Filter products by category ID"),
    skip: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db)
):
    return crud_product.get_products(db, category_id=category_id, skip=skip, limit=limit)

# Declared before "/{product_id}" so that "order" is not read as an id
@router.put("/order", response_model=List[ProductResponse])
def set_product_order(order: OrderUpdate, db: Session = Depends(get_db)):
    """Saves the order of products (usually those of one category), first to last."""
    return crud_product.set_product_order(db, ids=order.ids)

@router.get("/{product_id}", response_model=ProductResponse)
def read_product(product_id: int, db: Session = Depends(get_db)):
    product = crud_product.get_product_by_id(db, product_id=product_id)
    if not product:
        raise HTTPException(status_code=404, detail=f"Product with ID {product_id} not found.")
    return product

@router.post("/", response_model=ProductResponse, status_code=status.HTTP_201_CREATED)
def create_product(product_in: ProductCreate, db: Session = Depends(get_db)):
    return crud_product.create_product(db, product_in=product_in)

@router.put("/{product_id}", response_model=ProductResponse)
def update_product(product_id: int, product_in: ProductUpdate, db: Session = Depends(get_db)):
    product = crud_product.update_product(db, product_id=product_id, product_in=product_in)
    if not product:
        raise HTTPException(status_code=404, detail=f"Product with ID {product_id} not found.")
    return product

@router.delete("/{product_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_product(product_id: int, db: Session = Depends(get_db)):
    success = crud_product.delete_product(db, product_id=product_id)
    if not success:
        raise HTTPException(status_code=404, detail=f"Product with ID {product_id} not found.")
    return None
