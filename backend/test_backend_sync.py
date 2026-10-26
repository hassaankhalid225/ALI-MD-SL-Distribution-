import sys
import os

# Ensure backend root is on sys.path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from fastapi.testclient import TestClient
from app.main import app
from app.core.database import SessionLocal, Base, engine
from app.models.product import Product
from app.models.client import Client
from app.models.invoice import Invoice
from app.models.settings import AppSettingsModel

client = TestClient(app)

def run_tests():
    print("=== STARTING BACKEND SYNC TESTS ===")

    # 1. Test Health & Root
    res = client.get("/health")
    assert res.status_code == 200, f"Health check failed: {res.text}"
    print("[OK] Health check passed")

    # Verify unauthenticated request is blocked
    res_unauth = client.get("/api/v1/settings/")
    assert res_unauth.status_code == 401, f"Expected 401 without auth, got {res_unauth.status_code}"
    print("[OK] Unauthenticated access blocked with 401")

    # Login and set Authorization header
    login_res = client.post("/api/v1/auth/login", json={
        "email": "ali-md@system.com",
        "password": "ali123456"
    })
    assert login_res.status_code == 200, f"Login failed: {login_res.text}"
    token = login_res.json()["access_token"]
    client.headers.update({"Authorization": f"Bearer {token}"})
    print("[OK] Client authenticated successfully")

    # 2. Test Settings with new fields
    res = client.get("/api/v1/settings/")
    assert res.status_code == 200, f"Get settings failed: {res.text}"
    data = res.json()
    assert "invoice_section" in data
    assert "invoice_font_size" in data
    assert "invoice_product_font_size" in data
    assert "show_invoice_disclaimer" in data
    assert "enable_invoice_edit_every_time" in data
    print("[OK] Settings initial fields verified:", {
        "section": data.get("invoice_section"),
        "font_size": data.get("invoice_font_size"),
        "product_font_size": data.get("invoice_product_font_size"),
        "disclaimer": data.get("show_invoice_disclaimer"),
    })

    # Update settings
    res = client.put("/api/v1/settings/", json={
        "invoice_section": "B",
        "section_base_year": 2026,
        "invoice_font_size": 8.5,
        "invoice_product_font_size": 11.5,
        "show_invoice_disclaimer": False,
        "enable_invoice_edit_every_time": True,
    })
    assert res.status_code == 200, f"Update settings failed: {res.text}"
    updated = res.json()
    assert updated["invoice_section"] == "B"
    assert updated["invoice_font_size"] == 8.5
    assert updated["invoice_product_font_size"] == 11.5
    assert updated["show_invoice_disclaimer"] is False
    assert updated["enable_invoice_edit_every_time"] is True
    print("[OK] Settings update verified successfully")

    # 3. Test Negative Stock on Product
    # Create product with negative stock
    res = client.post("/api/v1/products/", json={
        "name": "Negative Test Product",
        "price": 10.0,
        "purchase_price": 5.0,
        "sku": "NEG-001",
        "quantity": -5
    })
    assert res.status_code == 201, f"Create product failed: {res.text}"
    p_data = res.json()
    assert p_data["quantity"] == -5
    prod_id = p_data["id"]
    print(f"[OK] Product created with negative quantity: {p_data['quantity']}")

    # Update product quantity further negative
    res = client.put(f"/api/v1/products/{prod_id}", json={
        "quantity": -12
    })
    assert res.status_code == 200, f"Update product failed: {res.text}"
    assert res.json()["quantity"] == -12
    assert res.json()["previous_quantity"] == -5
    assert res.json()["new_quantity"] == -12
    print(f"[OK] Product updated to negative quantity: {res.json()['quantity']}")

    # 4. Test Client Creation & Update with phone check
    res = client.post("/api/v1/clients/", json={
        "name": "Juan Perez",
        "phone_number": "600112233",
        "street_name": "Calle Mayor",
        "street_number": "10",
        "postal_code": "28001",
        "city": "Madrid",
        "province": "Madrid",
        "shop_name": "Perez Store",
        "balance": 50.0
    })
    assert res.status_code == 201, f"Create client failed: {res.text}"
    client_1_id = res.json()["id"]

    res2 = client.post("/api/v1/clients/", json={
        "name": "Maria Lopez",
        "phone_number": "600445566",
        "shop_name": "Lopez Cafe",
        "balance": 0.0
    })
    assert res2.status_code == 201
    client_2_id = res2.json()["id"]

    # Try to update Maria to Juan's phone number -> Should fail with 400
    res_dup = client.put(f"/api/v1/clients/{client_2_id}", json={
        "phone_number": "600112233"
    })
    assert res_dup.status_code == 400, "Should have rejected duplicate phone number"
    print("[OK] Client duplicate phone update correctly blocked with 400")

    # Update Juan's details (name, shop_name, address) keeping same phone -> Should succeed
    res_upd = client.put(f"/api/v1/clients/{client_1_id}", json={
        "name": "Juan Perez Updated",
        "phone_number": "600112233",
        "shop_name": "Perez Supermarket"
    })
    assert res_upd.status_code == 200
    assert res_upd.json()["name"] == "Juan Perez Updated"
    assert res_upd.json()["shop_name"] == "Perez Supermarket"
    print("[OK] Client update with same phone succeeded cleanly")

    # Update Juan's balance directly via patch
    res_bal = client.patch(f"/api/v1/clients/{client_1_id}/balance?new_balance=75.5")
    assert res_bal.status_code == 200
    assert res_bal.json()["balance"] == 75.5
    print("[OK] Client balance patch verified")

    # 5. Test Invoice Creation & Section Sequence
    # Check section sequence endpoint
    seq_res = client.get("/api/v1/invoices/sequence/next-section/B")
    assert seq_res.status_code == 200
    print("[OK] Section sequence initial response:", seq_res.json())

    # Create completed invoice with stock deduction and partial payment
    # Client has balance = 75.5.
    # Total = 100.0, paid = 60.0, balance_due = 40.0.
    # After completion, client balance should become 75.5 + 40.0 = 115.5.
    # Product stock was -12, ordered quantity = 3 -> new quantity should be -15.
    inv_payload = {
        "invoice_number": "B-2026-0001",
        "section": "B",
        "section_sequence": 0,
        "subtotal": 100.0,
        "discount": 0.0,
        "tax": 0.0,
        "total_amount": 100.0,
        "paid_amount": 60.0,
        "balance_due": 40.0,
        "previous_balance": 75.5,
        "total_outstanding": 115.5,
        "payment_method": "Cash",
        "template_style": "classic",
        "status": "completed",
        "client_id": client_1_id,
        "items": [
            {
                "product_name": "Negative Test Product",
                "unit_price": 10.0,
                "quantity": 3,
                "discount": 0.0,
                "total_price": 30.0
            }
        ]
    }

    inv_res = client.post("/api/v1/invoices/", json=inv_payload)
    assert inv_res.status_code == 201, f"Create invoice failed: {inv_res.text}"
    inv_data = inv_res.json()
    assert inv_data["section"] == "B"
    assert inv_data["paid_amount"] == 60.0
    assert inv_data["balance_due"] == 40.0
    assert inv_data["previous_balance"] == 75.5
    assert inv_data["total_outstanding"] == 115.5
    print("[OK] Invoice created with payment and section breakdown:", {
        "invoice_number": inv_data["invoice_number"],
        "section": inv_data["section"],
        "paid": inv_data["paid_amount"],
        "due": inv_data["balance_due"],
    })

    # Verify product stock auto-deducted into negative
    p_check = client.get(f"/api/v1/products/{prod_id}").json()
    assert p_check["quantity"] == -15, f"Expected -15 stock, got {p_check['quantity']}"
    print(f"[OK] Product stock successfully deducted to negative value: {p_check['quantity']}")

    # Verify client balance updated
    c_check = client.get(f"/api/v1/clients/{client_1_id}").json()
    assert c_check["balance"] == 115.5, f"Expected client balance 115.5, got {c_check['balance']}"
    print(f"[OK] Client balance successfully updated to: {c_check['balance']}")

    # 6. Test Query Invoices by Section
    sec_invs = client.get("/api/v1/invoices/section/B").json()
    assert len(sec_invs) >= 1
    assert sec_invs[0]["section"] == "B"
    print(f"[OK] Invoices for section B queried successfully: count = {len(sec_invs)}")

    # Verify next section sequence updated
    seq_res2 = client.get("/api/v1/invoices/sequence/next-section/B").json()
    assert seq_res2["next_section_sequence"] >= 1
    print("[OK] Next section sequence incremented:", seq_res2)

    print("\n=== ALL BACKEND SYNC TESTS PASSED SUCCESSFULLY! ===")

if __name__ == "__main__":
    run_tests()
