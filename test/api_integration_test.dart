import 'package:flutter_test/flutter_test.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:ali_pos_app/core/database/isar_service.dart';

void main() {
  test('Verify ApiClient connects to live Dokploy backend and fetches real data', () async {
    final client = ApiClient();
    final isHealthy = await client.checkHealth();
    expect(isHealthy, isTrue);

    final settings = await client.getSettings();
    expect(settings.shopName.isNotEmpty, isTrue);

    final categories = await client.getCategories();
    expect(categories.isNotEmpty, isTrue);

    final products = await client.getProducts();
    expect(products.isNotEmpty, isTrue);

    final clients = await client.getClients();
    expect(clients.isNotEmpty, isTrue);

    print('Live API test passed: ${categories.length} categories, ${products.length} products, ${clients.length} clients');
  });

  test('Verify LocalDatabaseService inits and syncs from live Dokploy backend', () async {
    final db = LocalDatabaseService();
    await db.init();

    expect(db.getCategories().isNotEmpty, isTrue);
    expect(db.getProducts().isNotEmpty, isTrue);
    expect(db.getClients().isNotEmpty, isTrue);
    expect(db.getSettings().shopName.isNotEmpty, isTrue);

    print('LocalDatabaseService live test passed: ${db.getProducts().length} products synced from PostgreSQL!');
  });
}
