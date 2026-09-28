"""
Seed Legacy Products from Old Software Screenshots
- Sets price = 50.0, purchase_price = 50.0, stock/quantity = 1,000,000
- Checks existing products in backend to prevent duplicates
- Matches categories to existing backend categories
"""

import sys
import re
import json
import urllib.request
import urllib.error

API_BASE_URL = "https://ali-md-sl.switch2i.tech/api/v1"

LEGACY_DATA = [
    {
        "category_alias": "Envases de Aluminium",
        "raw_category": "Envases de aluminio",
        "products": [
            "100ud plato rectangular 475cc",
            "100ud plato rectangular+tapa 590cc",
            "100ud plato rectangular+tapa 890cc",
            "125ud Plato rectangular+tapa 1100cc",
            "100ud plato rectangular+tapa 1180",
            "100ud plato rectangular+tapa 1500cc",
            "125ud envases de 935 pollo+tapa",
            "125ud envase de pollo 1400+tapa",
            "125ud Envase de pollo ovalado+tapa",
            "100ud Envase aluminio 1250cc",
            "100ud plato rectangular 1260cc",
            "L43 envases",
            "125ud envase pollo 1900cc",
            "Tapa envase 475cc 600ud caja",
            "Tapa 800ud caja 890cc",
            "Tapa 1000ud caja 590cc",
            "2600 tapa 500ud caja",
            "Tapa 1000ud caja 860cc",
            "100ud envases de aluminio +tapa 2200cc",
        ]
    },
    {
        "category_alias": "Envases de Carton",
        "raw_category": "Envases de cartuan",
        "products": [
            "50ud box kebab 500cc",
            "50ud box kebab 750cc",
            "100ud caja pizza 26x26",
            "100ud caja pizza 30x30",
            "100ud caja pizza 33x33",
            "100ud pizza caja 40x40",
            "1000ud Mesita pizza caja",
            "Box 750cc caja",
            "Box 500cc caja",
            "50ud box 1000cc",
            "Bolsa papel grande 250ud caja",
            "Bolsa papel pequeño 250cc caja",
            "Barqueta para fritos 250cc caja1000ud",
            "Barqueta kebab 1000ud caja",
            "Pizza caja 36x36",
            "Cofre kebab caja 450ud",
            "Barqueta kebab blanco caja 1000ud",
            "Tapa pollo aesado 1400cc 500und caja",
            "Chicken box pequeño 400ud",
            "Chicken box meduano 300ud",
            "Chicken box largo 200ud",
            "Chicken box grande 250ud",
            "Tapa 475cc 600ud caja",
            "590.Tapa 1000ud caja",
            "Envase durum para llevra",
            "Envase hamburguesa 450ud caja",
            "Barqueta patata fritos 400cc caja 1000ud",
        ]
    },
    {
        "category_alias": "Bolsa Camiseta",
        "raw_category": "Bolsa samiseta",
        "products": [
            "200ud bolsa camiseta 30x40",
            "200ud bolsa camiseta 35x50",
            "200ud bolsa camiseta 40x50",
            "1ud bolsa basura 85x105 10ud",
            "1ud rollo bolsa",
            "Papel kebab caja",
            "Papel kebab",
            "Bolsa verde 1kilo",
            "Bolsa camiseta 43x53 blanco ,1kilo",
            "50ud vaseo 350cc",
            "Guantes 10000mil caja",
            "35x43 bolsa camista 1kilo",
            "Bola camista 35x50 1kilo",
            "100 pajita mix color",
            "Bolsa caja 35x50 kilo",
            "Bolsa camiseta 42x53",
            "Bolsa basura caja",
            "Bolsa camiseta 35x43 caja",
            "Bolsa basura pequña azul",
            "Bolsa antigrasa grande",
            "Bolsa antigrasa pequena",
            "Bolsa 30x40 caja",
            "Bolsa 35x50 caja",
            "50ud vaso 500cc",
            "Bolsa grande sin asa",
            "Bocadillo Rayas Bolsa 1000ud",
        ]
    },
    {
        "category_alias": "Alimentos",
        "raw_category": "Alimentos",
        "products": [
            "Mayonesa Amd 10L",
            "Ketchup Mad 5L",
            "aceite amd freir 25L",
            "aceite girsol 25L",
            "orgeano 1kilo",
            "perejil 1kilo .",
            "ajo molido 1kilo",
            "Arroz basmati 20kilo",
            "Durum 25",
            "Duram 30cc",
            "Mayonesa orodon 10L",
            "10L picante",
            "Duram totlla 1620kg caja",
            "Duram tortillas 30cc",
            "Ketchup Orodon 5L",
            "Atta",
            "Ajo granulado",
            "Mayonesa Ligera Mad",
            "Harina frito",
            "Duram 25cm Gram65",
            "Heer arroz basmati",
            "Alto olico 80%",
            "Mayonesa Clasica",
            "Algerienne",
        ]
    },
    {
        "category_alias": "Qumicos",
        "raw_category": "Qumicos",
        "products": [
            "fregasuleo 5l",
            "lavavajilla manual",
            "lavavajilla maquina 5l",
            "abrillantador lavavajilla 5L",
            "desgrasante horno y plancha 5L",
            "desgrasante universal 5l",
            "limpiacristal universal 5L",
            "jabon de mano 5L",
            "Lejia alimentaria 2L",
            "Fariy",
            "Salvauñas pack 6ud",
            "Estropajo acero inox pack 12ud",
            "Estropajo acero inox 2ud",
            "Bayeta microfibra 30x40 10ud",
            "Cepillo escobs 1ud",
            "Palo metalico 1400m 1ud",
            "Fregona algodon 165g 1ud",
            "Guante L",
        ]
    },
    {
        "category_alias": "Envases XPS",
        "raw_category": "Envases xps",
        "products": [
            "100ud hambuguesa pequeña oro",
            "125ud hamburguesa granda oro",
            "200ud plat 3 compartimiento caja",
            "250ud hp10 caja",
            "500ud hb7 caja",
            "500ud hb6 caja",
            "Hp7 caja crema",
            "Hb9 caja 500un",
            "Plato 2 compartimiento caja",
            "Plato caña pequeño 15cm 1000ud caja",
            "Plato caña grande 26cm caja",
            "Plato caña medina 22cm caja 500ud",
            "Hp6 caja crema",
            "125 hb6 crema",
            "Grntinado durum 50ud",
            "MB 1 compartimentos caja",
            "Plato Cana 32cm caja",
        ]
    },
    {
        "category_alias": "Talonario Camarero",
        "raw_category": "Talonario camarero",
        "products": [
            "10ud talonario camarero simple pequeño",
            "10ud talonario camarero duplicado (pequeño)",
            "10ud talonario camarero simple (Grande)",
            "10ud talonario camarero duplicado (Grande)",
        ]
    },
    {
        "category_alias": "Alimentos",
        "raw_category": "FAVORITOS (Alimentos)",
        "products": [
            "Zeera",
            "PG chai",
            "Achar",
            "Picante bolsa",
            "Tapal Pati",
            "Jam-e-shiri .",
            "Rooh-e-Afzah",
        ]
    }
]

def normalize_text(text: str) -> str:
    """Normalize string for robust duplicate comparison."""
    if not text:
        return ""
    # Lowercase & strip
    s = text.lower().strip()
    # Normalize common spelling variations
    s = s.replace("aluminium", "aluminio")
    s = s.replace("envases", "envase")
    s = s.replace("cajas", "caja")
    # Replace symbols like '+' with space so 'Aluminio+Tapa' -> 'aluminio tapa'
    s = s.replace("+", " ")
    # Remove non-alphanumeric chars except spaces
    s = re.sub(r'[^a-z0-9\s]', '', s)
    # Collapse multiple whitespaces
    s = re.sub(r'\s+', ' ', s).strip()
    return s

def fetch_json(url: str):
    req = urllib.request.Request(url, headers={"User-Agent": "LegacySeeder/1.0"})
    with urllib.request.urlopen(req, timeout=15) as resp:
        return json.loads(resp.read().decode("utf-8"))

def post_json(url: str, payload: dict):
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=data,
        headers={"Content-Type": "application/json", "User-Agent": "LegacySeeder/1.0"},
        method="POST"
    )
    with urllib.request.urlopen(req, timeout=15) as resp:
        return json.loads(resp.read().decode("utf-8"))

def main():
    dry_run = "--dry-run" in sys.argv
    print("=" * 60)
    print("  ALI-MD-SL Legacy Products Seeder")
    print(f"  Mode: {'DRY RUN (No changes will be saved)' if dry_run else 'LIVE SEEDING'}")
    print("  Target API:", API_BASE_URL)
    print("=" * 60)

    # 1. Fetch Categories
    print("\n[1/3] Fetching existing categories from backend...")
    categories = fetch_json(f"{API_BASE_URL}/categories/")
    cat_map = {}
    for c in categories:
        cat_map[c["name"].lower().strip()] = c["id"]
        cat_map[normalize_text(c["name"])] = c["id"]
    print(f"  Found {len(categories)} categories: {', '.join([c['name'] for c in categories])}")

    # 2. Fetch Existing Products
    print("\n[2/3] Fetching existing products from backend...")
    existing_products = fetch_json(f"{API_BASE_URL}/products/?limit=5000")
    print(f"  Found {len(existing_products)} existing products in database.")

    existing_lookup = {}
    for p in existing_products:
        raw_name = p.get("name", "")
        norm = normalize_text(raw_name)
        if norm:
            existing_lookup[norm] = p

    # 3. Seed Products
    print("\n[3/3] Checking and seeding products...")
    total_processed = 0
    skipped_count = 0
    added_count = 0
    error_count = 0

    for group in LEGACY_DATA:
        cat_alias = group["category_alias"]
        raw_cat = group["raw_category"]
        products = group["products"]

        # Find category ID
        cat_id = cat_map.get(cat_alias.lower().strip()) or cat_map.get(normalize_text(cat_alias))
        if not cat_id:
            print(f"\n[!] Category '{cat_alias}' not found in backend. Creating it...")
            if not dry_run:
                try:
                    new_cat = post_json(f"{API_BASE_URL}/categories/", {"name": cat_alias, "description": ""})
                    cat_id = new_cat["id"]
                    cat_map[cat_alias.lower().strip()] = cat_id
                    cat_map[normalize_text(cat_alias)] = cat_id
                    print(f"  Created category '{cat_alias}' with ID {cat_id}")
                except Exception as e:
                    print(f"  Error creating category '{cat_alias}': {e}")
            else:
                cat_id = 999

        print(f"\n--- Group: {raw_cat} -> Category: {cat_alias} (ID: {cat_id}) ---")

        for prod_name in products:
            total_processed += 1
            norm_name = normalize_text(prod_name)

            if norm_name in existing_lookup:
                matched_p = existing_lookup[norm_name]
                print(f"  [SKIPPED] '{prod_name}' -> Already exists as ID {matched_p.get('id')} ('{matched_p.get('name')}')")
                skipped_count += 1
                continue

            # Product is not in DB -> Add it
            payload = {
                "name": prod_name.strip(),
                "price": 50.0,
                "purchase_price": 50.0,
                "quantity": 1000000,
                "category_id": cat_id
            }

            if dry_run:
                print(f"  [WOULD ADD] '{prod_name}' | Price: €50.0 | Cost: €50.0 | Stock: 1,000,000 | Cat: {cat_alias}")
                # Register in lookup to avoid self-duplicates in dataset
                existing_lookup[norm_name] = {"name": prod_name, "id": "NEW"}
                added_count += 1
            else:
                try:
                    res = post_json(f"{API_BASE_URL}/products/", payload)
                    print(f"  [ADDED] ID {res.get('id')}: '{prod_name}' | Stock: 1,000,000")
                    existing_lookup[norm_name] = res
                    added_count += 1
                except Exception as e:
                    print(f"  [ERROR] Failed to add '{prod_name}': {e}")
                    error_count += 1

    print("\n" + "=" * 60)
    print("  SEEDING COMPLETE SUMMARY")
    print("=" * 60)
    print(f"  Total items in legacy list: {total_processed}")
    print(f"  Already existed (skipped) : {skipped_count}")
    print(f"  Successfully added        : {added_count}")
    print(f"  Errors                    : {error_count}")
    print("=" * 60)

if __name__ == "__main__":
    main()
