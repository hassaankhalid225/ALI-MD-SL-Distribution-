from sqlalchemy.orm import Session
from app.models.settings import AppSettingsModel
from app.schemas.settings import AppSettingsUpdate

def get_settings(db: Session) -> AppSettingsModel:
    obj = db.query(AppSettingsModel).filter(AppSettingsModel.id == 1).first()
    if not obj:
        obj = AppSettingsModel(id=1)
        db.add(obj)
        db.commit()
        db.refresh(obj)
    return obj

def update_settings(db: Session, settings_in: AppSettingsUpdate) -> AppSettingsModel:
    db_obj = get_settings(db)
    update_data = settings_in.model_dump(exclude_unset=True)

    for field, value in update_data.items():
        if value is not None:
            setattr(db_obj, field, value)

    db.commit()
    db.refresh(db_obj)
    return db_obj
