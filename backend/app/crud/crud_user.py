from typing import Optional
from sqlalchemy.orm import Session
from app.models.user import User
from app.schemas.user import UserCreate, UserUpdate
from app.core.security import get_password_hash, verify_password

def get_user_by_id(db: Session, user_id: int) -> Optional[User]:
    return db.query(User).filter(User.id == user_id).first()

def get_user_by_email(db: Session, email: str) -> Optional[User]:
    clean_email = email.strip().lower()
    return db.query(User).filter(User.email == clean_email).first()

def authenticate_user(db: Session, email: str, password: str) -> Optional[User]:
    user = get_user_by_email(db, email)
    if not user:
        return None
    if not user.is_active:
        return None
    if not verify_password(password, user.hashed_password):
        return None
    return user

def create_user(db: Session, user_in: UserCreate) -> User:
    db_obj = User(
        email=user_in.email.strip().lower(),
        hashed_password=get_password_hash(user_in.password),
        full_name=user_in.full_name,
        role=user_in.role or "admin",
        is_active=user_in.is_active,
    )
    db.add(db_obj)
    db.commit()
    db.refresh(db_obj)
    return db_obj

def update_user(db: Session, db_user: User, user_in: UserUpdate) -> User:
    update_data = user_in.model_dump(exclude_unset=True)
    if "password" in update_data and update_data["password"]:
        update_data["hashed_password"] = get_password_hash(update_data.pop("password"))
    if "email" in update_data and update_data["email"]:
        update_data["email"] = update_data["email"].strip().lower()

    for field, value in update_data.items():
        if value is not None:
            setattr(db_user, field, value)

    db.commit()
    db.refresh(db_user)
    return db_user

def ensure_default_admin(
    db: Session,
    email: str = "ali-md@system.com",
    password: str = "ali123456",
    full_name: str = "Ali MD Admin"
) -> User:
    clean_email = email.strip().lower()
    user = db.query(User).filter(User.email == clean_email).first()
    if not user:
        user = User(
            email=clean_email,
            hashed_password=get_password_hash(password),
            full_name=full_name,
            role="admin",
            is_active=True
        )
        db.add(user)
        db.commit()
        db.refresh(user)
    else:
        # If password changed or not matching, re-hash and update to guarantee user request
        if not verify_password(password, user.hashed_password):
            user.hashed_password = get_password_hash(password)
            user.is_active = True
            db.commit()
            db.refresh(user)
    return user
