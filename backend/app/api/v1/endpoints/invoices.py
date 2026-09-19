from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from app.core.database import get_db
from app.schemas.invoice import InvoiceCreate, InvoiceUpdate, InvoiceResponse
from app.crud import crud_invoice

router = APIRouter()

@router.get("/", response_model=List[InvoiceResponse])
def read_invoices(
    client_id: Optional[int] = Query(None, description="Filter invoices by client ID"),
    status: Optional[str] = Query(None, description="Filter invoices by status (pending / completed)"),
    section: Optional[str] = Query(None, description="Filter invoices by section letter (e.g. A, B)"),
    skip: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db)
):
    return crud_invoice.get_invoices(db, client_id=client_id, status=status, section=section, skip=skip, limit=limit)

@router.get("/search", response_model=List[InvoiceResponse])
def search_invoices(q: str = Query(..., min_length=1), db: Session = Depends(get_db)):
    return crud_invoice.search_invoices(db, query=q)

@router.get("/section/{section}", response_model=List[InvoiceResponse])
def read_invoices_for_section(section: str, db: Session = Depends(get_db)):
    return crud_invoice.get_invoices_for_section(db, section=section)

@router.get("/sequence/next-ticket")
def get_next_ticket_number(db: Session = Depends(get_db)):
    seq = crud_invoice.get_next_ticket_sequence(db)
    return {"next_ticket_sequence": seq, "formatted_ticket_number": f"TICK-{seq:04d}"}

@router.get("/sequence/next-daily")
def get_next_daily_sequence(db: Session = Depends(get_db)):
    seq = crud_invoice.get_next_daily_sequence(db)
    return {"next_daily_sequence": seq}

@router.get("/sequence/next-section/{section}")
def get_next_section_sequence(section: str, db: Session = Depends(get_db)):
    clean = section.strip().upper()
    seq = crud_invoice.get_next_section_sequence(db, section=clean)
    count = crud_invoice.get_invoice_count_for_section(db, section=clean)
    return {"section": clean, "next_section_sequence": seq, "total_section_invoices": count}


@router.get("/{invoice_id}", response_model=InvoiceResponse)
def read_invoice(invoice_id: int, db: Session = Depends(get_db)):
    invoice = crud_invoice.get_invoice_by_id(db, invoice_id=invoice_id)
    if not invoice:
        raise HTTPException(status_code=404, detail=f"Invoice with ID {invoice_id} not found.")
    return invoice

@router.post("/", response_model=InvoiceResponse, status_code=status.HTTP_201_CREATED)
def create_invoice(invoice_in: InvoiceCreate, db: Session = Depends(get_db)):
    return crud_invoice.create_invoice(db, invoice_in=invoice_in)

@router.put("/{invoice_id}", response_model=InvoiceResponse)
def update_invoice(invoice_id: int, invoice_in: InvoiceUpdate, db: Session = Depends(get_db)):
    invoice = crud_invoice.update_invoice(db, invoice_id=invoice_id, invoice_in=invoice_in)
    if not invoice:
        raise HTTPException(status_code=404, detail=f"Invoice with ID {invoice_id} not found.")
    return invoice

@router.delete("/{invoice_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_invoice(invoice_id: int, db: Session = Depends(get_db)):
    success = crud_invoice.delete_invoice(db, invoice_id=invoice_id)
    if not success:
        raise HTTPException(status_code=404, detail=f"Invoice with ID {invoice_id} not found.")
    return None
