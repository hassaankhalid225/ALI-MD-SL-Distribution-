import 'isar_service.dart';

class SeedService {
  SeedService._();

  static Future<void> seedIfEmpty(LocalDatabaseService db) async {
    // Seed Categories & Products if category list is empty
    if (db.getCategories().isEmpty) {
      final beverages = await db.addCategory('Beverages', description: 'Refreshing drinks and coffees');
      final snacks = await db.addCategory('Snacks', description: 'Quick bites and confectionery');
      final grains = await db.addCategory('Grains', description: 'Staple grains and flour products');

      // Beverages
      await db.addProduct(name: 'Orange Juice', price: 3.50, sku: 'BEV-001', category: beverages);
      await db.addProduct(name: 'Mineral Water', price: 1.50, sku: 'BEV-002', category: beverages);
      await db.addProduct(name: 'Espresso', price: 2.75, sku: 'BEV-003', category: beverages);

      // Snacks
      await db.addProduct(name: 'Salted Crisps', price: 2.00, sku: 'SNK-001', category: snacks);
      await db.addProduct(name: 'Chocolate Bar', price: 1.80, sku: 'SNK-002', category: snacks);
      await db.addProduct(name: 'Fruit Mix', price: 4.20, sku: 'SNK-003', category: snacks);

      // Grains
      await db.addProduct(name: 'Premium Rice', price: 12.50, sku: 'GRN-001', category: grains);
      await db.addProduct(name: 'Organic Flour', price: 6.00, sku: 'GRN-002', category: grains);
      await db.addProduct(name: 'Oatmeal', price: 4.50, sku: 'GRN-003', category: grains);
    }

    // Seed Default Client if empty
    if (db.getClients().isEmpty) {
      await db.registerClient(
        name: 'Walk-in Customer',
        phoneNumber: '0000000000',
        email: 'walkin@store.local',
        address: 'In-Store',
      );
    }
  }
}
