from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.schemas.settings import AppSettingsUpdate, AppSettingsResponse
from app.crud import crud_settings

router = APIRouter()

@router.get("/", response_model=AppSettingsResponse)
def read_settings(db: Session = Depends(get_db)):
    return crud_settings.get_settings(db)

@router.put("/", response_model=AppSettingsResponse)
def update_settings(settings_in: AppSettingsUpdate, db: Session = Depends(get_db)):
    return crud_settings.update_settings(db, settings_in=settings_in)
