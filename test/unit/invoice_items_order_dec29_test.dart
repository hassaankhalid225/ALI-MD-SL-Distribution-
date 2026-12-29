import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _line(int id, String name) =>
    {'id': id, 'product_name': name, 'unit_price': 1.0, 'quantity': 1, 'total_price': 1.0};

void main() {
  test('products are shown in the order they were added, whatever order the server sends', () {
    // As the live server sent order A-195: the last five lines first
    final invoice = DBInvoice.fromJson({
      'id': 195,
      'invoice_number': 'A-195',
      'subtotal': 9.0,
      'tax': 0.0,
      'total_amount': 9.0,
      'items': [
        _line(4223, 'E'),
        _line(4224, 'F'),
        _line(4225, 'G'),
        _line(4219, 'A'),
        _line(4220, 'B'),
        _line(4221, 'C'),
        _line(4222, 'D'),
      ],
    });
    expect(invoice.items.map((i) => i.productName), ['A', 'B', 'C', 'D', 'E', 'F', 'G']);
  });

  test('lines without an id keep the order they came in', () {
    final invoice = DBInvoice.fromJson({
      'id': 1,
      'invoice_number': 'A-1',
      'subtotal': 2.0,
      'tax': 0.0,
      'total_amount': 2.0,
      'items': [
        {'product_name': 'Z', 'unit_price': 1.0, 'quantity': 1, 'total_price': 1.0},
        {'product_name': 'Y', 'unit_price': 1.0, 'quantity': 1, 'total_price': 1.0},
      ],
    });
    expect(invoice.items.map((i) => i.productName), ['Z', 'Y']);
  });
}
