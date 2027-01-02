import re
from sqlalchemy.orm import Session, selectinload
from sqlalchemy import or_, func
from typing import List, Optional
from datetime import datetime, date
from zoneinfo import ZoneInfo
from app.models.invoice import Invoice, InvoiceItem
from app.models.product import Product
from app.models.client import Client
from app.schemas.invoice import InvoiceCreate, InvoiceUpdate

def get_invoices(
    db: Session,
    client_id: Optional[int] = None,
    status: Optional[str] = None,
    section: Optional[str] = None,
    skip: int = 0,
    limit: int = 100
) -> List[Invoice]:
    # Items and customer are loaded in two extra queries instead of two per invoice
    query = db.query(Invoice).options(selectinload(Invoice.items), selectinload(Invoice.client))
    if client_id is not None:
        query = query.filter(Invoice.client_id == client_id)
    if status is not None:
        query = query.filter(Invoice.status == status)
    if section is not None:
        clean = section.strip().upper()
        query = query.filter(
            or_(
                Invoice.section == clean,
                Invoice.invoice_number.ilike(f"{clean}-%")
            )
        )
    return query.order_by(Invoice.issue_date.desc()).offset(skip).limit(limit).all()

def get_invoice_by_id(db: Session, invoice_id: int) -> Optional[Invoice]:
    return db.query(Invoice).filter(Invoice.id == invoice_id).first()

def get_invoices_for_section(db: Session, section: str) -> List[Invoice]:
    clean = section.strip().upper() if section else "A"
    return db.query(Invoice).filter(
        or_(
            Invoice.section == clean,
            Invoice.invoice_number.ilike(f"{clean}-%")
        )
    ).order_by(Invoice.issue_date.desc()).all()

def get_invoice_count_for_section(db: Session, section: str) -> int:
    clean = section.strip().upper() if section else "A"
    return db.query(Invoice).filter(
        or_(
            Invoice.section == clean,
            Invoice.invoice_number.ilike(f"{clean}-%")
        )
    ).count()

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

def _ticket_sequence(ticket_number: Optional[str]) -> Optional[int]:
    """12 for "T-0012"; None when there is no number at the end."""
    match = re.search(r"(\d+)\s*$", ticket_number or "")
    return int(match.group(1)) if match else None

SHOP_TIMEZONE = ZoneInfo("Europe/Madrid")


def shop_now() -> datetime:
    """The time in the shop (Madrid), without time zone like issue_date."""
    return datetime.now(SHOP_TIMEZONE).replace(tzinfo=None)


def ticket_year(ticket_date: Optional[datetime], issue_date: Optional[datetime]) -> Optional[int]:
    """The year a ticket counts in: the day it was given (older tickets have
    no ticket_date, then the order's date)."""
    when = ticket_date or issue_date
    return when.year if when else None


def get_next_ticket_sequence(db: Session, year: Optional[int] = None, exclude_id: Optional[int] = None) -> int:
    """One more than the highest ticket number given in [year] (this year by
    default): tickets start again at T-0001 every year."""
    year = year or shop_now().year
    query = db.query(Invoice.ticket_number, Invoice.ticket_date, Invoice.issue_date).filter(
        Invoice.ticket_number.isnot(None)
    )
    if exclude_id is not None:
        query = query.filter(Invoice.id != exclude_id)
    numbers = [
        _ticket_sequence(number)
        for number, given, issued in query.all()
        if ticket_year(given, issued) == year
    ]
    return max([n for n in numbers if n is not None], default=0) + 1


def _assign_ticket(db: Session, invoice: Invoice) -> None:
    """A finalized order gets the next ticket number of this year.

    The server gives the number, not the computer that finalizes: two
    computers finishing orders at the same time, or an older version of the
    program, would otherwise give the same number or continue last year's.
    """
    if invoice.status != "completed":
        return
    now = shop_now()
    invoice.ticket_date = now
    invoice.ticket_number = f"T-{get_next_ticket_sequence(db, now.year, exclude_id=invoice.id):04d}"

def get_next_section_sequence(db: Session, section: str) -> int:
    clean = section.strip().upper() if section else "A"
    invoices = db.query(Invoice).filter(
        or_(
            Invoice.section == clean,
            Invoice.invoice_number.ilike(f"{clean}-%")
        )
    ).all()
    if not invoices:
        return 0
    max_seq = max([inv.section_sequence for inv in invoices] + [-1])
    return max_seq + 1

def deduct_stock_for_invoice(db: Session, invoice: Invoice):
    """
    Deducts stock for all items in the invoice.
    Supports negative stock inventory without restriction.
    """
    for item in invoice.items:
        clean_name = item.product_name.strip()
        product = db.query(Product).filter(
            func.lower(Product.name) == func.lower(clean_name)
        ).first()
        if product:
            product.previous_quantity = product.quantity
            product.quantity -= item.quantity
            product.new_quantity = product.quantity

def update_client_balance_for_invoice(db: Session, invoice: Invoice):
    """
    Updates client debt ledger when invoice is finalized.
    If unpaid portion exists, it increases client's balance.
    If surplus was paid, it decreases prior debt.
    """
    if not invoice.client_id:
        return
    client = db.query(Client).filter(Client.id == invoice.client_id).first()
    if not client:
        return
    if invoice.paid_amount < invoice.total_amount:
        client.balance = round(client.balance + invoice.balance_due, 2)
    else:
        surplus = invoice.paid_amount - invoice.total_amount
        client.balance = max(0.0, round(client.balance - surplus, 2))

def create_invoice(db: Session, invoice_in: InvoiceCreate) -> Invoice:
    db_invoice = Invoice(
        invoice_number=invoice_in.invoice_number.strip(),
        section=invoice_in.section.strip().upper() if invoice_in.section else "A",
        section_sequence=invoice_in.section_sequence,
        issue_date=invoice_in.issue_date or datetime.utcnow(),
        subtotal=invoice_in.subtotal,
        discount=invoice_in.discount,
        tax=invoice_in.tax,
        total_amount=invoice_in.total_amount,
        paid_amount=invoice_in.paid_amount,
        balance_due=invoice_in.balance_due,
        previous_balance=invoice_in.previous_balance,
        total_outstanding=invoice_in.total_outstanding,
        payment_method=invoice_in.payment_method,
        template_style=invoice_in.template_style,
        status=invoice_in.status,
        ticket_number=None,  # given below when the order is finalized
        client_id=invoice_in.client_id
    )
    db.add(db_invoice)
    db.flush()
    _assign_ticket(db, db_invoice)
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

    if db_invoice.status == "completed":
        deduct_stock_for_invoice(db, db_invoice)
        update_client_balance_for_invoice(db, db_invoice)
        db.commit()
        db.refresh(db_invoice)

    return db_invoice

def update_invoice(db: Session, invoice_id: int, invoice_in: InvoiceUpdate) -> Optional[Invoice]:
    db_obj = get_invoice_by_id(db, invoice_id)
    if not db_obj:
        return None

    was_completed = (db_obj.status == "completed")
    update_data = invoice_in.model_dump(exclude_unset=True)
    # The ticket number is given by the server when the order is finalized
    update_data.pop("ticket_number", None)

    # Replace line items (edited pending order). Done before the completion step below,
    # so stock is deducted for the final list of products.
    new_items = update_data.pop("items", None)
    if new_items is not None:
        db_obj.items = [
            InvoiceItem(
                product_name=item["product_name"].strip(),
                unit_price=item.get("unit_price", 0.0),
                quantity=item.get("quantity", 1),
                discount=item.get("discount", 0.0),
                total_price=item.get("total_price", 0.0),
            )
            for item in new_items
        ]

    for field, value in update_data.items():
        if field == "section" and isinstance(value, str):
            value = value.strip().upper()
        setattr(db_obj, field, value)

    if not was_completed and db_obj.status == "completed":
        _assign_ticket(db, db_obj)
        deduct_stock_for_invoice(db, db_obj)
        update_client_balance_for_invoice(db, db_obj)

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

