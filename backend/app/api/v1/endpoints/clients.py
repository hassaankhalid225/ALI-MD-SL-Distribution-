from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List
from app.core.database import get_db
from app.schemas.client import ClientCreate, ClientUpdate, ClientResponse
from app.crud import crud_client

router = APIRouter()

@router.get("/", response_model=List[ClientResponse])
def read_clients(skip: int = 0, limit: int = 100, db: Session = Depends(get_db)):
    return crud_client.get_clients(db, skip=skip, limit=limit)

@router.get("/search", response_model=List[ClientResponse])
def search_clients(q: str = Query(..., min_length=1), db: Session = Depends(get_db)):
    return crud_client.search_clients(db, query=q)

@router.get("/phone/{phone_number}", response_model=ClientResponse)
def get_client_by_phone(phone_number: str, db: Session = Depends(get_db)):
    client = crud_client.get_client_by_phone(db, phone_number=phone_number)
    if not client:
        raise HTTPException(status_code=404, detail=f"Client with phone {phone_number} not found.")
    return client

@router.get("/{client_id}", response_model=ClientResponse)
def read_client(client_id: int, db: Session = Depends(get_db)):
    client = crud_client.get_client_by_id(db, client_id=client_id)
    if not client:
        raise HTTPException(status_code=404, detail=f"Client with ID {client_id} not found.")
    return client

@router.post("/", response_model=ClientResponse, status_code=status.HTTP_201_CREATED)
def create_client(client_in: ClientCreate, db: Session = Depends(get_db)):
    return crud_client.create_client(db, client_in=client_in)

@router.put("/{client_id}", response_model=ClientResponse)
def update_client(client_id: int, client_in: ClientUpdate, db: Session = Depends(get_db)):
    client = crud_client.update_client(db, client_id=client_id, client_in=client_in)
    if not client:
        raise HTTPException(status_code=404, detail=f"Client with ID {client_id} not found.")
    return client

@router.patch("/{client_id}/balance", response_model=ClientResponse)
def update_client_balance(client_id: int, new_balance: float = Query(..., description="New customer balance"), db: Session = Depends(get_db)):
    client = crud_client.get_client_by_id(db, client_id=client_id)
    if not client:
        raise HTTPException(status_code=404, detail=f"Client with ID {client_id} not found.")
    client.balance = new_balance
    db.commit()
    db.refresh(client)
    return client

@router.post("/{client_id}/payment", response_model=ClientResponse)
def record_client_payment(client_id: int, amount: float = Query(..., gt=0, description="Amount the customer paid"), db: Session = Depends(get_db)):
    """Records a payment from the customer: reduces the pending balance (never below 0)."""
    client = crud_client.get_client_by_id(db, client_id=client_id)
    if not client:
        raise HTTPException(status_code=404, detail=f"Client with ID {client_id} not found.")
    client.balance = max(0.0, round((client.balance or 0.0) - amount, 2))
    db.commit()
    db.refresh(client)
    return client

@router.delete("/{client_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_client(client_id: int, db: Session = Depends(get_db)):
    success = crud_client.delete_client(db, client_id=client_id)
    if not success:
        raise HTTPException(status_code=404, detail=f"Client with ID {client_id} not found.")
    return None
