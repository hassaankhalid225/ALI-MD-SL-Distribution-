import 'package:flutter_test/flutter_test.dart';
import 'package:ali_pos_app/core/database/isar_service.dart';
import 'package:ali_pos_app/features/client/data/models/client_model.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_item_model.dart';
import 'package:ali_pos_app/features/settings/data/models/app_settings_model.dart';

void main() {
  group('Client Editing Tests', () {
    late LocalDatabaseService db;

    setUp(() {
      db = LocalDatabaseService();
    });

    test('updateClient successfully edits client details', () async {
      final client = await db.registerClient(
        name: 'Original Customer',
        phoneNumber: '600111222',
        streetName: 'Calle Mayor',
        streetNumber: '1',
        postalCode: '28001',
        city: 'Madrid',
        province: 'Madrid',
      );

      final updatedClient = client.copyWith(
        name: 'Edited Customer Name',
        phoneNumber: '600999888',
        streetName: 'Avenida de la Paz',
        streetNumber: '10B',
        city: 'Toledo',
        province: 'Toledo',
        shopName: 'Döner Kebab Palace',
      );

      final result = await db.updateClient(updatedClient);

      expect(result.name, equals('Edited Customer Name'));
      expect(result.phoneNumber, equals('600999888'));
      expect(result.city, equals('Toledo'));
      expect(result.shopName, equals('Döner Kebab Palace'));

      final fromDb = db.getClients().firstWhere((c) => c.id == client.id);
      expect(fromDb.name, equals('Edited Customer Name'));
      expect(fromDb.phoneNumber, equals('600999888'));
      expect(fromDb.city, equals('Toledo'));
    });

    test('updateClient prevents phone number collision with another customer', () async {
      final client1 = await db.registerClient(
        name: 'Customer One',
        phoneNumber: '611111111',
        streetName: 'Street 1',
        streetNumber: '1',
        postalCode: '28001',
        city: 'Madrid',
        province: 'Madrid',
      );

      await db.registerClient(
        name: 'Customer Two',
        phoneNumber: '622222222',
        streetName: 'Street 2',
        streetNumber: '2',
        postalCode: '28002',
        city: 'Madrid',
        province: 'Madrid',
      );

      // Attempt to change client1's phone number to client2's phone number
      final colliding = client1.copyWith(phoneNumber: '622222222');

      expect(
        () async => await db.updateClient(colliding),
        throwsException,
      );
    });
  });

  group('Negative Stock & Stock Deduction Tests', () {
    late LocalDatabaseService db;

    setUp(() {
      db = LocalDatabaseService();
    });

    test('Product stock can be set to negative directly', () async {
      final prod = await db.addProduct(
        name: 'Negative Stock Item',
        price: 15.0,
        quantity: -5,
      );

      expect(prod.quantity, equals(-5));

      final updated = await db.updateProduct(
        id: prod.id,
        name: prod.name,
        price: prod.price,
        quantity: -12,
      );

      expect(updated.quantity, equals(-12));
    });

    test('Completing an invoice deducts stock into negative values without error', () async {
      final prod = await db.addProduct(
        name: 'Box 1000cc',
        price: 20.0,
        quantity: 2, // starting with 2 in stock
      );

      final invoice = DBInvoice(
        id: 0,
        section: 'A',
        sectionSequence: 1,
        invoiceNumber: 'A-1',
        issueDate: DateTime.now(),
        subtotal: 100.0,
        tax: 0.0,
        totalAmount: 100.0,
        status: 'completed',
        items: [
          DBInvoiceItem(
            productName: 'Box 1000cc',
            unitPrice: 20.0,
            quantity: 5, // selling 5 items
            totalPrice: 100.0,
          ),
        ],
      );

      await db.createInvoice(invoice);

      final checkProd = db.getProducts().firstWhere((p) => p.id == prod.id);
      expect(checkProd.quantity, equals(-3)); // 2 - 5 = -3
      expect(checkProd.previousQuantity, equals(2));
    });
  });

  group('Invoice Settings Font Size Tests', () {
    test('Default font sizes have compact header and large product table', () {
      final settings = AppSettings();
      expect(settings.invoiceFontSize, equals(8.0)); // compact header
      expect(settings.invoiceProductFontSize, equals(11.0)); // large product items
    });

    test('AppSettings copyWith and JSON serialization preserves font sizes', () {
      final settings = AppSettings(
        invoiceFontSize: 7.5,
        invoiceProductFontSize: 12.5,
      );

      final json = settings.toJson();
      expect(json['invoiceFontSize'], equals(7.5));
      expect(json['invoiceProductFontSize'], equals(12.5));

      final loaded = AppSettings.fromJson(json);
      expect(loaded.invoiceFontSize, equals(7.5));
      expect(loaded.invoiceProductFontSize, equals(12.5));
    });
  });
}
