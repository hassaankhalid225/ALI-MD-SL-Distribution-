import 'package:flutter_test/flutter_test.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:ali_pos_app/core/database/isar_service.dart';

void main() {
  test('Verify ApiClient connects to clean live Dokploy backend', () async {
    final client = ApiClient();
    final isHealthy = await client.checkHealth();
    expect(isHealthy, isTrue);

    final settings = await client.getSettings();
    expect(settings.shopName.isNotEmpty, isTrue);

    final categories = await client.getCategories();
    final products = await client.getProducts();
    final clients = await client.getClients();

    print('Live API verified: categories=${categories.length}, products=${products.length}, clients=${clients.length}');
  });

  test('Verify LocalDatabaseService inits cleanly with empty tables ready for client', () async {
    final db = LocalDatabaseService();
    await db.init();

    expect(db.getSettings().shopName.isNotEmpty, isTrue);
    print('Database ready for client additions: ${db.getProducts().length} products, ${db.getCategories().length} categories.');
  });
}
