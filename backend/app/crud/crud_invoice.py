from sqlalchemy.orm import Session
from sqlalchemy import or_, func
from typing import List, Optional
from datetime import datetime, date
from app.models.invoice import Invoice, InvoiceItem
from app.schemas.invoice import InvoiceCreate, InvoiceUpdate

def get_invoices(
    db: Session,
    client_id: Optional[int] = None,
    status: Optional[str] = None,
    skip: int = 0,
    limit: int = 100
) -> List[Invoice]:
    query = db.query(Invoice)
    if client_id is not None:
        query = query.filter(Invoice.client_id == client_id)
    if status is not None:
        query = query.filter(Invoice.status == status)
    return query.order_by(Invoice.issue_date.desc()).offset(skip).limit(limit).all()

def get_invoice_by_id(db: Session, invoice_id: int) -> Optional[Invoice]:
    return db.query(Invoice).filter(Invoice.id == invoice_id).first()

def search_invoices(db: Session, query: str) -> List[Invoice]:
    q = f"%{query.strip()}%"
    return db.query(Invoice).filter(
        or_(
            Invoice.invoice_number.ilike(q),
            Invoice.ticket_number.ilike(q),
        )
    ).order_by(Invoice.issue_date.desc()).all()

def get_next_daily_sequence(db: Session, target_date: Optional[date] = None) -> int:
    if target_date is None:
        target_date = date.today()
    count = db.query(Invoice).filter(
        func.date(Invoice.issue_date) == target_date
    ).count()
    return count + 1

def get_next_ticket_sequence(db: Session) -> int:
    count = db.query(Invoice).filter(Invoice.ticket_number.isnot(None)).count()
    return count + 1

def create_invoice(db: Session, invoice_in: InvoiceCreate) -> Invoice:
    db_invoice = Invoice(
        invoice_number=invoice_in.invoice_number.strip(),
        issue_date=invoice_in.issue_date or datetime.utcnow(),
        subtotal=invoice_in.subtotal,
        discount=invoice_in.discount,
        tax=invoice_in.tax,
        total_amount=invoice_in.total_amount,
        template_style=invoice_in.template_style,
        status=invoice_in.status,
        ticket_number=invoice_in.ticket_number.strip() if invoice_in.ticket_number else None,
        client_id=invoice_in.client_id
    )
    db.add(db_invoice)
    db.commit()
    db.refresh(db_invoice)

    for item_in in invoice_in.items:
        db_item = InvoiceItem(
            invoice_id=db_invoice.id,
            product_name=item_in.product_name.strip(),
            unit_price=item_in.unit_price,
            quantity=item_in.quantity,
            discount=item_in.discount,
            total_price=item_in.total_price
        )
        db.add(db_item)
    
    db.commit()
    db.refresh(db_invoice)
    return db_invoice

def update_invoice(db: Session, invoice_id: int, invoice_in: InvoiceUpdate) -> Optional[Invoice]:
    db_obj = get_invoice_by_id(db, invoice_id)
    if not db_obj:
        return None

    update_data = invoice_in.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(db_obj, field, value)

    db.commit()
    db.refresh(db_obj)
    return db_obj

def delete_invoice(db: Session, invoice_id: int) -> bool:
    db_obj = get_invoice_by_id(db, invoice_id)
    if not db_obj:
        return False
    db.delete(db_obj)
    db.commit()
    return True
