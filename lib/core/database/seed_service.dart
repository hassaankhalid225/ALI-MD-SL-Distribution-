import 'isar_service.dart';

class SeedService {
  SeedService._();

  static Future<void> seedIfEmpty(LocalDatabaseService db) async {
    if (db.getCategories().isEmpty) {
      final bebidas = await db.addCategory('Bebidas', description: 'Refrescos, caf\u00e9 y bebidas');
      final snacks = await db.addCategory('Aperitivos', description: 'Snacks y golosinas');
      final granos = await db.addCategory('Granos', description: 'Arroz, harina y productos basicos');

      await db.addProduct(name: 'Zumo de Naranja', price: 3.50, purchasePrice: 2.00, sku: 'BEB-001', category: bebidas, company: 'Natural', quantity: 50);
      await db.addProduct(name: 'Agua Mineral', price: 1.50, purchasePrice: 0.80, sku: 'BEB-002', category: bebidas, company: 'Vittel', quantity: 100);
      await db.addProduct(name: 'Coca-Cola 1.5L', price: 2.75, purchasePrice: 1.50, sku: 'BEB-003', category: bebidas, company: 'Coca-Cola', quantity: 80);
      await db.addProduct(name: 'Cerveza Rubia', price: 2.00, purchasePrice: 1.00, sku: 'BEB-004', category: bebidas, company: 'Estrella', quantity: 60);

      await db.addProduct(name: 'Papas Fritas', price: 2.00, purchasePrice: 1.00, sku: 'SNK-001', category: snacks, company: 'Lays', quantity: 40);
      await db.addProduct(name: 'Tabla de Chocolate', price: 1.80, purchasePrice: 0.90, sku: 'SNK-002', category: snacks, company: 'Milka', quantity: 30);
      await db.addProduct(name: 'Frutos Mixtos', price: 4.20, purchasePrice: 2.50, sku: 'SNK-003', category: snacks, quantity: 25);

      await db.addProduct(name: 'Arroz Basmati 5kg', price: 9.50, purchasePrice: 6.00, sku: 'GRA-001', category: granos, company: 'Tilda', quantity: 40);
      await db.addProduct(name: 'Aceite de Cocina 1L', price: 3.40, purchasePrice: 2.00, sku: 'GRA-002', category: granos, company: 'Borges', quantity: 50);
      await db.addProduct(name: 'Azucar 1kg', price: 1.10, purchasePrice: 0.60, sku: 'GRA-003', category: granos, quantity: 60);
      await db.addProduct(name: 'Surf Excel 500g', price: 1.70, purchasePrice: 1.00, sku: 'LIM-001', category: granos, company: 'Surf', quantity: 35);
      await db.addProduct(name: 'Agua Mineral 500ml', price: 0.40, purchasePrice: 0.20, sku: 'BEB-005', category: bebidas, company: 'Vittel', quantity: 120);
    }

    if (db.getClients().isEmpty) {
      await db.registerClient(
        name: 'Cliente General',
        phoneNumber: '0000000000',
        streetName: 'Sin Direccion',
        streetNumber: '0',
        postalCode: '28000',
        city: 'Madrid',
        province: 'Madrid',
        email: 'general@tienda.local',
        shopName: 'Tienda',
      );
    }
  }
}
