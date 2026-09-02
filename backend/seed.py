import sys
import os

# Ensure backend root is in sys.path
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from app.core.database import SessionLocal, Base, engine
from app.crud import crud_category, crud_product, crud_client, crud_settings
from app.schemas.category import CategoryCreate
from app.schemas.product import ProductCreate
from app.schemas.client import ClientCreate

def seed_db():
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()

    try:
        # Check if categories already exist
        categories = crud_category.get_categories(db)
        if not categories:
            print("[SEED] Seeding Categories & Products...")
            cat_envases = crud_category.create_category(db, CategoryCreate(name="Envases pp redondo", description="Envases redondos con tapa"))
            cat_rollos = crud_category.create_category(db, CategoryCreate(name="Rollo", description="Rollos de papel termico y aluminio"))
            cat_aluminio = crud_category.create_category(db, CategoryCreate(name="Envases de aluminio", description="Contenedores de aluminio"))
            cat_servilletas = crud_category.create_category(db, CategoryCreate(name="Servilleta", description="Servilletas y tenedores"))
            cat_alimentos = crud_category.create_category(db, CategoryCreate(name="Alimentos", description="Aceites, salsas y especias"))
            cat_bebidas = crud_category.create_category(db, CategoryCreate(name="Bebidas", description="Refrescos y bebidas"))
            cat_granos = crud_category.create_category(db, CategoryCreate(name="Granos", description="Arroz, harina y legumbres"))

            # Products
            crud_product.create_product(db, ProductCreate(name="300ud Envases pp redondo 1000cc + tapa", price=55.00, purchase_price=35.00, sku="ENV-001", category_id=cat_envases.id, quantity=100))
            crud_product.create_product(db, ProductCreate(name="125ud envase de pollo 1400+tapa", price=16.50, purchase_price=10.00, sku="ENV-002", category_id=cat_envases.id, quantity=80))

            crud_product.create_product(db, ProductCreate(name="Rollo papel termico 50ud 57x50", price=4.50, purchase_price=2.50, sku="ROL-001", category_id=cat_rollos.id, quantity=150))
            crud_product.create_product(db, ProductCreate(name="4ud rollo papel termico 80x80", price=11.00, purchase_price=6.50, sku="ROL-002", category_id=cat_rollos.id, quantity=120))

            crud_product.create_product(db, ProductCreate(name="500ud hb7 caja", price=28.00, purchase_price=18.00, sku="ALU-001", category_id=cat_aluminio.id, quantity=60))

            crud_product.create_product(db, ProductCreate(name="100ud Tenedores", price=26.00, purchase_price=15.00, sku="SER-001", category_id=cat_servilletas.id, quantity=90))
            crud_product.create_product(db, ProductCreate(name="Servilleta 30x30 AMO", price=22.00, purchase_price=12.00, sku="SER-002", category_id=cat_servilletas.id, quantity=70))

            crud_product.create_product(db, ProductCreate(name="Mayonesa Amd 10L", price=14.00, purchase_price=8.50, sku="ALI-001", category_id=cat_alimentos.id, company="AMD", quantity=50))
            crud_product.create_product(db, ProductCreate(name="Ketchup Mad 5L", price=14.00, purchase_price=8.50, sku="ALI-002", category_id=cat_alimentos.id, company="MAD", quantity=50))
            crud_product.create_product(db, ProductCreate(name="Aceite amd freir 25L", price=38.00, purchase_price=24.00, sku="ALI-003", category_id=cat_alimentos.id, company="AMD", quantity=40))
            crud_product.create_product(db, ProductCreate(name="10L picante", price=31.00, purchase_price=19.00, sku="ALI-004", category_id=cat_alimentos.id, quantity=30))
            crud_product.create_product(db, ProductCreate(name="Duram tortillas 30cc", price=16.50, purchase_price=10.00, sku="ALI-005", category_id=cat_alimentos.id, quantity=45))
            crud_product.create_product(db, ProductCreate(name="Ajo granulado", price=6.50, purchase_price=3.50, sku="ALI-006", category_id=cat_alimentos.id, quantity=40))

            crud_product.create_product(db, ProductCreate(name="Coca-Cola 1.5L", price=2.75, purchase_price=1.50, sku="BEB-001", category_id=cat_bebidas.id, company="Coca-Cola", quantity=80))
            crud_product.create_product(db, ProductCreate(name="Agua Mineral 500ml", price=0.40, purchase_price=0.20, sku="BEB-002", category_id=cat_bebidas.id, quantity=120))

            crud_product.create_product(db, ProductCreate(name="Arroz Basmati 5kg", price=9.50, purchase_price=6.00, sku="GRA-001", category_id=cat_granos.id, company="Tilda", quantity=40))
            crud_product.create_product(db, ProductCreate(name="Azucar 1kg", price=1.10, purchase_price=0.60, sku="GRA-002", category_id=cat_granos.id, quantity=60))

        # Check clients
        clients = crud_client.get_clients(db)
        if not clients:
            print("[SEED] Seeding Clients...")
            crud_client.create_client(db, ClientCreate(name="doner_kebab", phone_number="657390839", street_name="Antojitos de mi jesus", street_number="64", postal_code="12600", city="La Vall d'Uixo", province="Castello", email="doner@kebab.local", shop_name="Doner Kebab"))
            crud_client.create_client(db, ClientCreate(name="Restaurante delio", phone_number="632112233", street_name="Calle mayor", street_number="12", postal_code="28001", city="Madrid", province="Madrid", shop_name="Restaurante Delio"))
            crud_client.create_client(db, ClientCreate(name="Hot & spicy kebab", phone_number="654998877", street_name="Av. de la Paz", street_number="8", postal_code="45001", city="Toledo", province="Toledo", shop_name="Hot & Spicy"))
            crud_client.create_client(db, ClientCreate(name="Turkish kebab pozuelo", phone_number="677112233", street_name="Calle Real", street_number="45", postal_code="28223", city="Pozuelo de Alarcon", province="Madrid", shop_name="Turkish Kebab"))
            crud_client.create_client(db, ClientCreate(name="Cliente General", phone_number="0000000000", street_name="Sin Direccion", street_number="0", postal_code="28000", city="Madrid", province="Madrid", email="general@tienda.local", shop_name="Tienda"))

        # Initialize Settings
        crud_settings.get_settings(db)
        print("[SUCCESS] Database seeding completed successfully!")

    finally:
        db.close()

if __name__ == "__main__":
    seed_db()
