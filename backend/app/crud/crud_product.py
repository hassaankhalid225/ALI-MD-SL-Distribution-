from sqlalchemy.orm import Session
from typing import List, Optional
from app.models.product import Product
from app.schemas.product import ProductCreate, ProductUpdate

def get_products(db: Session, category_id: Optional[int] = None, skip: int = 0, limit: int = 100) -> List[Product]:
    query = db.query(Product)
    if category_id is not None:
        query = query.filter(Product.category_id == category_id)
    return query.order_by(Product.id).offset(skip).limit(limit).all()

def get_product_by_id(db: Session, product_id: int) -> Optional[Product]:
    return db.query(Product).filter(Product.id == product_id).first()

def create_product(db: Session, product_in: ProductCreate) -> Product:
    db_obj = Product(
        name=product_in.name.strip(),
        price=product_in.price,
        purchase_price=product_in.purchase_price,
        sku=product_in.sku.strip() if product_in.sku else None,
        company=product_in.company.strip() if product_in.company else None,
        category_id=product_in.category_id,
        quantity=product_in.quantity,
        previous_quantity=product_in.quantity,
        new_quantity=product_in.quantity
    )
    db.add(db_obj)
    db.commit()
    db.refresh(db_obj)
    return db_obj

def update_product(db: Session, product_id: int, product_in: ProductUpdate) -> Optional[Product]:
    db_obj = get_product_by_id(db, product_id)
    if not db_obj:
        return None

    update_data = product_in.model_dump(exclude_unset=True)
    if "name" in update_data and update_data["name"]:
        update_data["name"] = update_data["name"].strip()
    if "sku" in update_data and update_data["sku"]:
        update_data["sku"] = update_data["sku"].strip()
    if "company" in update_data and update_data["company"]:
        update_data["company"] = update_data["company"].strip()

    if "quantity" in update_data:
        db_obj.previous_quantity = db_obj.quantity
        db_obj.new_quantity = update_data["quantity"]

    for field, value in update_data.items():
        setattr(db_obj, field, value)

    db.commit()
    db.refresh(db_obj)
    return db_obj

def delete_product(db: Session, product_id: int) -> bool:
    db_obj = get_product_by_id(db, product_id)
    if not db_obj:
        return False
    db.delete(db_obj)
    db.commit()
    return True
