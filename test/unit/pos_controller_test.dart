import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ali_pos_app/features/pos/presentation/controllers/pos_controller.dart';
import 'package:ali_pos_app/features/product/data/models/product_model.dart';
import 'package:ali_pos_app/features/settings/data/models/app_settings_model.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_item_model.dart';
import 'package:ali_pos_app/features/client/data/models/client_model.dart';
import 'package:ali_pos_app/core/database/isar_service.dart';
import 'package:ali_pos_app/core/utils/invoice_number_generator.dart';

void main() {
  group('PosController Unit Tests', () {
    late ProviderContainer container;
    late DBProduct sampleProduct1;
    late DBProduct sampleProduct2;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          dbServiceProvider.overrideWithValue(LocalDatabaseService(inMemoryOnly: true)),
        ],
      );
      sampleProduct1 = DBProduct(id: 1, name: 'Espresso', price: 2.50, sku: 'BEV-1');
      sampleProduct2 = DBProduct(id: 2, name: 'Chocolate Bar', price: 1.50, sku: 'SNK-1');
    });

    tearDown(() {
      container.dispose();
    });

    test('Initial POS state is empty', () {
      final state = container.read(posControllerProvider);
      expect(state.cartItems, isEmpty);
      expect(state.grossSubtotal, equals(0.0));
      expect(state.netTotalPayable, equals(0.0));
    });

    test('addProductToCart appends product or increments quantity', () {
      final controller = container.read(posControllerProvider.notifier);

      controller.addProductToCart(sampleProduct1);
      var state = container.read(posControllerProvider);
      expect(state.cartItems.length, equals(1));
      expect(state.cartItems.first.quantity, equals(1));
      expect(state.grossSubtotal, equals(2.50));

      // Adding same product again increments quantity
      controller.addProductToCart(sampleProduct1);
      state = container.read(posControllerProvider);
      expect(state.cartItems.length, equals(1));
      expect(state.cartItems.first.quantity, equals(2));
      expect(state.grossSubtotal, equals(5.00));

      // Adding second product appends new row
      controller.addProductToCart(sampleProduct2);
      state = container.read(posControllerProvider);
      expect(state.cartItems.length, equals(2));
      expect(state.grossSubtotal, equals(6.50));
    });

    test('updateProductPrice updates override price and subtotal', () {
      final controller = container.read(posControllerProvider.notifier);
      controller.addProductToCart(sampleProduct1); // $2.50 x 1

      controller.updateProductPrice(1, 3.00);
      final state = container.read(posControllerProvider);
      expect(state.cartItems.first.overridePrice, equals(3.00));
      expect(state.grossSubtotal, equals(3.00));
    });

    test('updateProductQuantity updates quantity or removes if <= 0', () {
      final controller = container.read(posControllerProvider.notifier);
      controller.addProductToCart(sampleProduct1); // qty 1

      controller.updateProductQuantity(1, 5);
      var state = container.read(posControllerProvider);
      expect(state.cartItems.first.quantity, equals(5));

      controller.updateProductQuantity(1, 0);
      state = container.read(posControllerProvider);
      expect(state.cartItems, isEmpty);
    });

    test('AppSettings defaults use the local store branding and Euro currency', () {
      final defaultSettings = AppSettings();
      expect(defaultSettings.shopName, equals('ALI MD SL'));
      expect(defaultSettings.currencySymbol, equals('€'));
      expect(defaultSettings.enableInvoiceEditEveryTime, isFalse);

      final jsonDefault = AppSettings.fromJson({});
      expect(jsonDefault.shopName, equals('ALI MD SL'));
      expect(jsonDefault.currencySymbol, equals('€'));
      expect(jsonDefault.enableInvoiceEditEveryTime, isFalse);

      final enabledSetting = defaultSettings.copyWith(enableInvoiceEditEveryTime: true);
      expect(enabledSetting.enableInvoiceEditEveryTime, isTrue);
      final jsonEnabled = AppSettings.fromJson(enabledSetting.toJson());
      expect(jsonEnabled.enableInvoiceEditEveryTime, isTrue);
    });

    test('setDiscount clamps discount so it never exceeds Gross Subtotal', () {
      final controller = container.read(posControllerProvider.notifier);
      controller.addProductToCart(sampleProduct1); // $2.50

      controller.setDiscount(10.0); // Excessive discount
      final state = container.read(posControllerProvider);
      expect(state.discount, equals(2.50)); // Clamped to gross subtotal
    });

    test('Calculations formula: Net = Gross + Tax - Discount', () {
      final controller = container.read(posControllerProvider.notifier);
      controller.updateTaxRate(10.0); // 10% tax rate
      controller.addProductToCart(sampleProduct1); // $2.50 x 2 = $5.00
      controller.addProductToCart(sampleProduct1);

      controller.setDiscount(1.00);

      final state = container.read(posControllerProvider);
      expect(state.grossSubtotal, equals(5.00));
      expect(state.taxAmount, equals(0.50));
      expect(state.discount, equals(1.00));
      expect(state.netTotalPayable, equals(4.50)); // 5.00 + 0.50 - 1.00
    });

    test('Section-based invoice numbering starts from 0 and increments correctly', () async {
      final db = container.read(dbServiceProvider);

      // Section A starts at 0
      final seqA0 = db.getNextSectionSequence('A');
      expect(seqA0, equals(0));

      final invA0Number = InvoiceNumberGenerator.generate(section: 'A', sequence: seqA0);
      expect(invA0Number, equals('A-0'));

      // Create invoice A-0
      final invA0 = DBInvoice(
        id: 0,
        section: 'A',
        sectionSequence: 0,
        invoiceNumber: invA0Number,
        subtotal: 10.0,
        tax: 0.0,
        totalAmount: 10.0,
        items: [],
      );
      await db.createInvoice(invA0);

      // Next invoice in Section A must be 1 (A-1)
      final seqA1 = db.getNextSectionSequence('A');
      expect(seqA1, equals(1));
      expect(InvoiceNumberGenerator.generate(section: 'A', sequence: seqA1), equals('A-1'));

      // New Section B starts from 0 independently
      final seqB0 = db.getNextSectionSequence('B');
      expect(seqB0, equals(0));
      expect(InvoiceNumberGenerator.generate(section: 'B', sequence: seqB0), equals('B-0'));
    });

    test('loadPendingInvoice loads items and customer into POS for editing in Image 2 state', () async {
      final db = container.read(dbServiceProvider);
      final controller = container.read(posControllerProvider.notifier);

      final client = DBClient(id: 99, name: 'Hot & spicy kebab', phoneNumber: '654321987');
      final pendingInvoice = DBInvoice(
        id: 101,
        section: 'A',
        sectionSequence: 0,
        invoiceNumber: 'A-0',
        status: 'pending',
        client: client,
        subtotal: 165.0,
        tax: 0.0,
        totalAmount: 165.0,
        items: [
          DBInvoiceItem(
            productName: '300ud Envases pp redondo 1000cc + tapa',
            unitPrice: 55.0,
            quantity: 3,
            totalPrice: 165.0,
          ),
        ],
      );

      // Load into POS
      controller.loadPendingInvoice(pendingInvoice, db);

      final state = container.read(posControllerProvider);
      expect(state.editingPendingInvoice, isNotNull);
      expect(state.editingPendingInvoice!.invoiceNumber, equals('A-0'));
      expect(state.selectedClient?.name, equals('Hot & spicy kebab'));
      expect(state.cartItems.length, equals(1));
      expect(state.cartItems.first.product.name, equals('300ud Envases pp redondo 1000cc + tapa'));
      expect(state.cartItems.first.quantity, equals(3));
      expect(state.cartItems.first.overridePrice, equals(55.0));
      expect(state.grossSubtotal, equals(165.0));
    });

    test('Finalizing a pending order keeps the EXACT SAME invoice number and does not create a new one', () async {
      final db = container.read(dbServiceProvider);
      final controller = container.read(posControllerProvider.notifier);

      final client = DBClient(id: 200, name: 'Tapas Bar', phoneNumber: '611222333');
      final originalInvoice = DBInvoice(
        id: 201,
        section: 'A',
        sectionSequence: 5,
        invoiceNumber: 'A-5',
        status: 'pending',
        client: client,
        subtotal: 50.0,
        tax: 0.0,
        totalAmount: 50.0,
        items: [
          DBInvoiceItem(
            productName: 'Sample Tapas',
            unitPrice: 25.0,
            quantity: 2,
            totalPrice: 50.0,
          ),
        ],
      );
      await db.createInvoice(originalInvoice);
      final initialCount = db.getInvoices().length;

      // Finalize the pending order
      await controller.finalizePendingOrder(
        null as dynamic, // BuildContext is only used for showSnackBar/showPrintPreview if mounted
        originalInvoice,
      );

      // Verify: Total invoices in database did not increase (same invoice)
      expect(db.getInvoices().length, equals(initialCount));

      // Verify: Invoice number remained identical ('A-5'), status became 'completed', and ticketNumber assigned
      final updated = db.getInvoices().firstWhere((i) => i.id == 201);
      expect(updated.invoiceNumber, equals('A-5'));
      expect(updated.status, equals('completed'));
      expect(updated.ticketNumber, startsWith('T-'));
    });
  });
}
