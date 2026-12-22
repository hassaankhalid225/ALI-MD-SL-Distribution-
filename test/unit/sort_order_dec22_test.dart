import 'dart:convert';

import 'package:ali_pos_app/core/database/isar_service.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Server with two categories and four products; records the order requests.
MockClient _server(List<http.Request> saved, {int orderStatus = 200}) {
  return MockClient((request) async {
    final path = request.url.path;
    if (request.method == 'PUT' && path.endsWith('/order')) {
      saved.add(request);
      return http.Response('[]', orderStatus);
    }
    if (path.endsWith('/categories/')) {
      return http.Response(
        json.encode([
          {'id': 1, 'name': 'Rollo', 'sort_order': 2},
          {'id': 4, 'name': 'Envases', 'sort_order': 1},
        ]),
        200,
      );
    }
    if (path.endsWith('/products/')) {
      return http.Response(
        json.encode([
          {'id': 10, 'name': 'Rollo A', 'price': 1.0, 'sort_order': 0, 'category': {'id': 1, 'name': 'Rollo'}},
          {'id': 11, 'name': 'Rollo B', 'price': 1.0, 'sort_order': 0, 'category': {'id': 1, 'name': 'Rollo'}},
          {'id': 20, 'name': 'Envase A', 'price': 1.0, 'sort_order': 2, 'category': {'id': 4, 'name': 'Envases'}},
          {'id': 21, 'name': 'Envase B', 'price': 1.0, 'sort_order': 1, 'category': {'id': 4, 'name': 'Envases'}},
        ]),
        200,
      );
    }
    return http.Response('[]', 200);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Order chosen by the shop', () {
    test('categories and products follow the saved order, then creation order', () async {
      final db = LocalDatabaseService(apiClient: ApiClient(baseUrl: 'http://test/api/v1', client: _server([])));
      await db.syncFromBackend();

      expect(db.getCategories().map((c) => c.name), ['Envases', 'Rollo']);
      // "Todos": category by category in the order of the bar
      expect(db.getProducts().map((p) => p.id), [21, 20, 10, 11]);
      expect(db.getProductsByCategory(4).map((p) => p.id), [21, 20]);
    });

    test('a new order is sent to the server and shown straight away', () async {
      final saved = <http.Request>[];
      final db = LocalDatabaseService(apiClient: ApiClient(baseUrl: 'http://test/api/v1', client: _server(saved)));
      await db.syncFromBackend();

      await db.saveProductOrder([11, 10]);
      await db.saveCategoryOrder([1, 4]);

      expect(saved.map((r) => r.url.path), ['/api/v1/products/order', '/api/v1/categories/order']);
      expect(json.decode(saved.first.body), {'ids': [11, 10]});
      expect(db.getCategories().map((c) => c.id), [1, 4]);
      expect(db.getProducts().map((p) => p.id), [11, 10, 21, 20]);
    });

    test('an old server gives a clear message and nothing changes', () async {
      final db = LocalDatabaseService(
        apiClient: ApiClient(baseUrl: 'http://test/api/v1', client: _server([], orderStatus: 422)),
      );
      await db.syncFromBackend();

      await expectLater(
        db.saveCategoryOrder([1, 4]),
        throwsA(predicate((e) => e.toString().contains('actualizar'))),
      );
      expect(db.getCategories().map((c) => c.id), [4, 1]);
    });

    test('new categories and products go at the end of their list', () async {
      final db = LocalDatabaseService(inMemoryOnly: true);
      final first = await db.addCategory('Primera');
      final second = await db.addCategory('Segunda');
      await db.saveCategoryOrder([second.id, first.id]);
      final third = await db.addCategory('Tercera');
      expect(db.getCategories().map((c) => c.id), [second.id, first.id, third.id]);

      final a = await db.addProduct(name: 'A', price: 1, category: first);
      final b = await db.addProduct(name: 'B', price: 1, category: first);
      await db.saveProductOrder([b.id, a.id]);
      final c = await db.addProduct(name: 'C', price: 1, category: first);
      expect(db.getProductsByCategory(first.id).map((p) => p.id), [b.id, a.id, c.id]);
    });
  });
}
