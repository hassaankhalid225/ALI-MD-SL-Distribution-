import 'dart:convert';

import 'package:ali_pos_app/core/database/isar_service.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:ali_pos_app/features/billing/presentation/templates/a4_invoice_template.dart';
import 'package:ali_pos_app/features/billing/presentation/templates/thermal_receipt_template.dart';
import 'package:ali_pos_app/features/client/data/models/client_model.dart';
import 'package:ali_pos_app/features/client/presentation/widgets/daily_sales_view.dart';
import 'package:ali_pos_app/features/settings/data/models/app_settings_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

DBInvoice _invoice(String number, DateTime date, {String status = 'completed', double total = 0, double paid = 0, String method = 'Cash'}) {
  return DBInvoice(
    id: 0,
    invoiceNumber: number,
    issueDate: date,
    subtotal: total,
    tax: 0,
    totalAmount: total,
    paidAmount: paid,
    balanceDue: total - paid > 0 ? total - paid : 0,
    status: status,
    paymentMethod: method,
    items: [],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Product tiles keep their place', () {
    test('products, clients and categories are kept in id order whatever the server order', () async {
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/products/')) {
          return http.Response(
            json.encode([
              {'id': 37, 'name': 'Duram 30', 'price': 18.0},
              {'id': 5, 'name': 'Saag', 'price': 5.5},
              {'id': 255, 'name': 'HP-7 Caja Crema', 'price': 19.0},
              {'id': 12, 'name': 'Box 750cc', 'price': 40.0},
            ]),
            200,
          );
        }
        if (path.endsWith('/clients/')) {
          return http.Response(
            json.encode([
              {'id': 9, 'name': 'Kebab B'},
              {'id': 2, 'name': 'Kebab A'},
            ]),
            200,
          );
        }
        if (path.endsWith('/categories/')) {
          return http.Response(
            json.encode([
              {'id': 4, 'name': 'Envases'},
              {'id': 1, 'name': 'Rollos'},
            ]),
            200,
          );
        }
        if (path.endsWith('/invoices/')) return http.Response('[]', 200);
        return http.Response('{}', 404);
      });

      final db = LocalDatabaseService(apiClient: ApiClient(baseUrl: 'http://test/api/v1', client: client));
      await db.syncFromBackend();

      expect(db.getProducts().map((p) => p.id), [5, 12, 37, 255]);
      expect(db.getClients().map((c) => c.id), [2, 9]);
      expect(db.getCategories().map((c) => c.id), [1, 4]);
    });

    test('all invoices are requested, not only the server default of 100', () async {
      Uri? asked;
      final client = MockClient((request) async {
        asked = request.url;
        return http.Response('[]', 200);
      });
      await ApiClient(baseUrl: 'http://test/api/v1', client: client).getInvoices();
      expect(asked!.queryParameters['limit'], '5000');
    });
  });

  group('Daily sales', () {
    final day = DateTime(2026, 12, 21);

    test('only invoices of the chosen day are listed, newest first', () {
      final invoices = [
        _invoice('A-1', DateTime(2026, 12, 20, 23, 59)),
        _invoice('A-2', DateTime(2026, 12, 21, 9, 15)),
        _invoice('A-3', DateTime(2026, 12, 21, 18, 40)),
        _invoice('A-4', DateTime(2026, 12, 22, 0, 1)),
      ];
      expect(invoicesOfDay(invoices, day).map((i) => i.invoiceNumber), ['A-3', 'A-2']);
    });

    test('totals count completed sales and keep pending orders apart', () {
      final summary = DailySalesSummary.of([
        _invoice('A-1', day, total: 100, paid: 100, method: 'Cash'),
        _invoice('A-2', day, total: 80, paid: 50, method: 'Card'),
        _invoice('A-3', day, total: 40, paid: 0),
        _invoice('A-4', day, status: 'pending', total: 166),
      ]);

      expect(summary.salesCount, 3);
      expect(summary.salesTotal, 220);
      expect(summary.collected, 150);
      expect(summary.onCredit, 70);
      expect(summary.pendingCount, 1);
      expect(summary.pendingTotal, 166);
      expect(summary.collectedByMethod, {'Cash': 100.0, 'Card': 50.0});
    });

    test('change handed back to a walk-in customer is not counted as money taken', () {
      final regular = _invoice('A-6', day, total: 30, paid: 50, method: 'Cash')
        ..client = DBClient(id: 1, name: 'Ankara kebab', phoneNumber: '611000001');
      final summary = DailySalesSummary.of([
        // Walk-in pays with a 20 note for 18: 2 back in change
        _invoice('A-5', day, total: 18, paid: 20, method: 'Cash'),
        // A customer paying more than the sale settles older debt: all of it was taken
        regular,
      ]);

      expect(summary.collected, 68);
      expect(summary.collectedByMethod, {'Cash': 68.0});
    });
  });

  group('Printed copies', () {
    final invoice = _invoice('A-7', DateTime(2026, 12, 19, 17, 14), total: 166, paid: 0);
    final settings = AppSettings(languageCode: 'es');

    test('an A4 invoice is one page, and one page per copy when copies are asked for', () async {
      final single = await A4InvoiceTemplate.build(invoice, settings);
      expect(single.document.pdfPageList.pages.length, 1);

      final twoCopies = await A4InvoiceTemplate.build(invoice, settings, null, null, null, null, null, 2);
      expect(twoCopies.document.pdfPageList.pages.length, 2);
    });

    test('a ticket is one page, and one page per copy when copies are asked for', () async {
      final single = await ThermalReceiptTemplate.build(invoice, settings);
      expect(single.document.pdfPageList.pages.length, 1);

      final threeCopies = await ThermalReceiptTemplate.build(invoice, settings, null, null, null, 3);
      expect(threeCopies.document.pdfPageList.pages.length, 3);
    });
  });
}
