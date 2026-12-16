import 'dart:convert';

import 'package:ali_pos_app/core/database/isar_service.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_item_model.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A small stand-in for the invoices API. [storesItemsOnUpdate] false behaves
/// like the older server, which ignores products sent on update.
class FakeInvoiceServer {
  FakeInvoiceServer({required this.storesItemsOnUpdate, this.failCreate = false});

  final bool storesItemsOnUpdate;
  bool failCreate;
  final Map<int, Map<String, dynamic>> invoices = {};

  /// Product lists for which stock was deducted (once per completed invoice).
  final List<List<String>> stockDeductions = [];
  int _nextId = 1;
  final List<String> calls = [];

  static const _updatable = [
    'status', 'paid_amount', 'balance_due', 'previous_balance', 'total_outstanding', 'payment_method',
    'template_style', 'ticket_number', 'total_amount', 'discount', 'tax', 'section', 'section_sequence',
  ];

  int addPending(List<Map<String, dynamic>> items) {
    final id = _nextId++;
    invoices[id] = {
      'id': id,
      'invoice_number': 'A-3',
      'section': 'A',
      'section_sequence': 3,
      'issue_date': '2026-12-13T18:06:00',
      'subtotal': 87.0,
      'total_amount': 87.0,
      'status': 'pending',
      'client_id': 11,
      'client': {'id': 11, 'name': 'Arganda kebab', 'phone_number': '632165490'},
      'items': items,
    };
    return id;
  }

  void _complete(Map<String, dynamic> invoice) {
    stockDeductions.add([for (final i in invoice['items'] as List) i['product_name'] as String]);
  }

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    calls.add('${request.method} $path');
    final match = RegExp(r'/invoices/(\d+)$').firstMatch(path);
    if (path.endsWith('/products/') || path.endsWith('/clients/')) return http.Response('[]', 200);

    if (request.method == 'POST' && path.endsWith('/invoices/')) {
      if (failCreate) return http.Response('{"detail":"boom"}', 500);
      final body = json.decode(request.body) as Map<String, dynamic>;
      final id = _nextId++;
      final invoice = {...body, 'id': id, 'client': {'id': body['client_id'], 'name': 'Arganda kebab'}};
      invoices[id] = invoice;
      if (invoice['status'] == 'completed') _complete(invoice);
      return http.Response(json.encode(invoice), 201);
    }
    if (match == null) return http.Response('not found', 404);
    final id = int.parse(match.group(1)!);
    final invoice = invoices[id];
    if (invoice == null) return http.Response('{"detail":"not found"}', 404);

    switch (request.method) {
      case 'GET':
        return http.Response(json.encode(invoice), 200);
      case 'DELETE':
        invoices.remove(id);
        return http.Response('', 204);
      case 'PUT':
        final body = json.decode(request.body) as Map<String, dynamic>;
        final wasCompleted = invoice['status'] == 'completed';
        for (final field in _updatable) {
          if (body.containsKey(field)) invoice[field] = body[field];
        }
        if (storesItemsOnUpdate) {
          if (body.containsKey('items')) invoice['items'] = body['items'];
          if (body.containsKey('subtotal')) invoice['subtotal'] = body['subtotal'];
        }
        if (!wasCompleted && invoice['status'] == 'completed') _complete(invoice);
        return http.Response(json.encode(invoice), 200);
    }
    return http.Response('unsupported', 405);
  }
}

Map<String, dynamic> _item(String name, double price) =>
    {'product_name': name, 'unit_price': price, 'quantity': 1, 'discount': 0.0, 'total_price': price};

LocalDatabaseService _service(FakeInvoiceServer server) => LocalDatabaseService(
      apiClient: ApiClient(baseUrl: 'http://pos.test/api/v1', client: MockClient(server.handle)),
    );

/// What the POS does on "Cobrar / Finalizar" after products were added to a pending order.
DBInvoice _finalizedWithAddedProducts(Map<String, dynamic> pendingJson) {
  final invoice = DBInvoice.fromJson(pendingJson);
  invoice.items = [
    ...invoice.items,
    DBInvoiceItem(productName: 'White Chana', unitPrice: 7.5, quantity: 1, totalPrice: 7.5),
    DBInvoiceItem(productName: 'Rooh-e-Afzah', unitPrice: 5.0, quantity: 1, totalPrice: 5.0),
  ];
  invoice.subtotal = 99.5;
  invoice.totalAmount = 99.5;
  invoice.paidAmount = 50.0;
  invoice.balanceDue = 49.5;
  invoice.status = 'completed';
  invoice.ticketNumber = 'T-0002';
  return invoice;
}

final _original = [_item('Cuchillo Plast Ps 100ud', 2.0), _item('600ud Envases Redondo', 85.0)];
const _allFour = ['Cuchillo Plast Ps 100ud', '600ud Envases Redondo', 'White Chana', 'Rooh-e-Afzah'];

void main() {
  test('older server: added products are saved and stock is deducted once', () async {
    final server = FakeInvoiceServer(storesItemsOnUpdate: false);
    final id = server.addPending(_original);
    final db = _service(server);

    final saved = await db.updateInvoice(_finalizedWithAddedProducts(server.invoices[id]!));

    expect(saved.items.map((i) => i.productName), _allFour);
    expect(saved.status, 'completed');
    expect(saved.invoiceNumber, 'A-3');
    expect(saved.totalAmount, 99.5);
    expect(saved.issueDate, DateTime.parse('2026-12-13T18:06:00'));
    expect(server.invoices.keys, [saved.id], reason: 'the old pending copy is replaced, not duplicated');
    expect(server.stockDeductions, [_allFour]);
  });

  test('updated server: products are stored on the same invoice, stock deducted once', () async {
    final server = FakeInvoiceServer(storesItemsOnUpdate: true);
    final id = server.addPending(_original);
    final db = _service(server);

    final saved = await db.updateInvoice(_finalizedWithAddedProducts(server.invoices[id]!));

    expect(saved.id, id);
    expect(saved.items.map((i) => i.productName), _allFour);
    expect(server.calls.where((c) => c.startsWith('DELETE')), isEmpty);
    expect(server.stockDeductions, [_allFour]);
  });

  test('unchanged products: a plain update, nothing replaced', () async {
    final server = FakeInvoiceServer(storesItemsOnUpdate: false);
    final id = server.addPending(_original);
    final db = _service(server);
    final invoice = DBInvoice.fromJson(server.invoices[id]!)..status = 'completed';

    final saved = await db.updateInvoice(invoice);

    expect(saved.id, id);
    expect(server.calls.where((c) => c.startsWith('DELETE') || c.startsWith('POST')), isEmpty);
    expect(server.stockDeductions.length, 1);
  });

  test('older server: if saving fails, the original pending order is put back', () async {
    final server = FakeInvoiceServer(storesItemsOnUpdate: false);
    final id = server.addPending(_original);
    final edited = _finalizedWithAddedProducts(server.invoices[id]!);

    // The first create (with the new products) fails; let the restore go through.
    var creates = 0;
    final client = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/invoices/')) {
        creates++;
        server.failCreate = creates == 1;
      }
      return server.handle(request);
    });
    final failingDb = LocalDatabaseService(apiClient: ApiClient(baseUrl: 'http://pos.test/api/v1', client: client));

    await expectLater(failingDb.updateInvoice(edited), throwsException);

    final remaining = server.invoices.values.toList();
    expect(remaining, hasLength(1));
    expect(remaining.single['status'], 'pending');
    expect((remaining.single['items'] as List).length, 2);
    expect(remaining.single['invoice_number'], 'A-3');
    expect(server.stockDeductions, isEmpty);
  });
}
