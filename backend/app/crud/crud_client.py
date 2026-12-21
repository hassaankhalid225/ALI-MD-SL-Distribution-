from sqlalchemy.orm import Session
from sqlalchemy import or_
from typing import List, Optional
from app.models.client import Client
from app.schemas.client import ClientCreate, ClientUpdate

def get_clients(db: Session, skip: int = 0, limit: int = 100) -> List[Client]:
    return db.query(Client).order_by(Client.id).offset(skip).limit(limit).all()

def get_client_by_id(db: Session, client_id: int) -> Optional[Client]:
    return db.query(Client).filter(Client.id == client_id).first()

def get_client_by_phone(db: Session, phone_number: str) -> Optional[Client]:
    return db.query(Client).filter(Client.phone_number == phone_number.strip()).first()

def search_clients(db: Session, query: str) -> List[Client]:
    q = f"%{query.strip()}%"
    return db.query(Client).filter(
        or_(
            Client.name.ilike(q),
            Client.phone_number.ilike(q),
            Client.street_name.ilike(q),
            Client.city.ilike(q),
            Client.shop_name.ilike(q),
            Client.cnic.ilike(q),
            Client.email.ilike(q)
        )
    ).all()

def create_client(db: Session, client_in: ClientCreate) -> Client:
    db_obj = Client(
        name=client_in.name.strip(),
        phone_number=client_in.phone_number.strip(),
        street_name=client_in.street_name.strip(),
        street_number=client_in.street_number.strip(),
        postal_code=client_in.postal_code.strip(),
        city=client_in.city.strip(),
        province=client_in.province.strip(),
        email=client_in.email.strip() if client_in.email else None,
        cnic=client_in.cnic.strip() if client_in.cnic else None,
        shop_name=client_in.shop_name.strip() if client_in.shop_name else None,
        balance=client_in.balance,
        notes=client_in.notes.strip() if client_in.notes else None,
    )
    db.add(db_obj)
    db.commit()
    db.refresh(db_obj)
    return db_obj

def update_client(db: Session, client_id: int, client_in: ClientUpdate) -> Optional[Client]:
    db_obj = get_client_by_id(db, client_id)
    if not db_obj:
        return None

    update_data = client_in.model_dump(exclude_unset=True)
    for field in ["name", "phone_number", "street_name", "street_number", "postal_code", "city", "province", "email", "cnic", "shop_name", "notes"]:
        if field in update_data and isinstance(update_data[field], str):
            update_data[field] = update_data[field].strip()

    for field, value in update_data.items():
        setattr(db_obj, field, value)

    db.commit()
    db.refresh(db_obj)
    return db_obj

def delete_client(db: Session, client_id: int) -> bool:
    db_obj = get_client_by_id(db, client_id)
    if not db_obj:
        return False
    db.delete(db_obj)
    db.commit()
    return True
