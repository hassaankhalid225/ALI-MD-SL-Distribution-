from sqlalchemy.orm import Session
from typing import List, Optional
from app.models.category import Category
from app.schemas.category import CategoryCreate, CategoryUpdate

def get_categories(db: Session, skip: int = 0, limit: int = 100) -> List[Category]:
    return db.query(Category).order_by(Category.id).offset(skip).limit(limit).all()

def get_category_by_id(db: Session, category_id: int) -> Optional[Category]:
    return db.query(Category).filter(Category.id == category_id).first()

def create_category(db: Session, category_in: CategoryCreate) -> Category:
    db_obj = Category(
        name=category_in.name.strip(),
        description=category_in.description.strip() if category_in.description else None
    )
    db.add(db_obj)
    db.commit()
    db.refresh(db_obj)
    return db_obj

def update_category(db: Session, category_id: int, category_in: CategoryUpdate) -> Optional[Category]:
    db_obj = get_category_by_id(db, category_id)
    if not db_obj:
        return None
    
    update_data = category_in.model_dump(exclude_unset=True)
    if "name" in update_data and update_data["name"]:
        update_data["name"] = update_data["name"].strip()
    if "description" in update_data and update_data["description"]:
        update_data["description"] = update_data["description"].strip()

    for field, value in update_data.items():
        setattr(db_obj, field, value)

    db.commit()
    db.refresh(db_obj)
    return db_obj

def delete_category(db: Session, category_id: int) -> bool:
    db_obj = get_category_by_id(db, category_id)
    if not db_obj:
        return False
    db.delete(db_obj)
    db.commit()
    return True
