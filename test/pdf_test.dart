import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_item_model.dart';
import 'package:ali_pos_app/features/client/data/models/client_model.dart';
import 'package:ali_pos_app/features/settings/data/models/app_settings_model.dart';
import 'package:ali_pos_app/features/billing/presentation/templates/a4_invoice_template.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Test A4InvoiceTemplate build method', () async {
    final client = DBClient(
      id: 1,
      name: 'Restaurante delio',
      phoneNumber: '632112233',
      streetName: 'Calle mayor',
      streetNumber: '12',
      postalCode: '28001',
      city: 'Madrid',
      province: 'Madrid',
    );

    final invoice = DBInvoice(
      id: 1,
      invoiceNumber: 'INV-20260831-0001',
      ticketNumber: 'INV-20260831-0001',
      issueDate: DateTime(2026, 8, 31, 10, 25),
      subtotal: 72.97,
      tax: 0.0,
      totalAmount: 72.97,
      client: client,
      items: [
        DBInvoiceItem(
          productName: '125ud envase de pollo 1400+tapa',
          quantity: 1,
          unitPrice: 16.50,
          totalPrice: 16.50,
        ),
        DBInvoiceItem(
          productName: 'Servilleta 30x30 AMO',
          quantity: 1,
          unitPrice: 22.00,
          totalPrice: 22.00,
        ),
        DBInvoiceItem(
          productName: '10L picante',
          quantity: 1,
          unitPrice: 31.00,
          totalPrice: 31.00,
        ),
      ],
    );

    final settings = AppSettings(
      shopName: 'ALI MD SL',
      shopSubtitle: 'DISTRIBUCIÓN',
      currencySymbol: '€',
    );

    final pdf = await A4InvoiceTemplate.build(invoice, settings);
    final pdfBytes = await pdf.save();

    final file = File('test_output.pdf');
    await file.writeAsBytes(pdfBytes);
    expect(pdfBytes.isNotEmpty, isTrue);
    print('A4InvoiceTemplate build test passed!');
  });
}
