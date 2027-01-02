import 'dart:convert';

import 'package:ali_pos_app/core/database/isar_service.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Tickets start again every year: this year's dates, so the next-ticket test
// counts them
final _y = DateTime.now().year;

Map<String, dynamic> _invoice(int id, String number, String? ticket, String date) => {
      'id': id,
      'invoice_number': number,
      'section': number.split('-').first,
      'section_sequence': int.parse(number.split('-').last),
      'ticket_number': ticket,
      'status': ticket == null ? 'pending' : 'completed',
      'issue_date': date,
      'subtotal': 1.0,
      'tax': 0.0,
      'total_amount': 1.0,
      'items': [],
    };

/// Orders finished in another order than they were taken (as the shop does),
/// one order made on a computer with a wrong clock, and a deleted ticket (T-0003).
MockClient _server() {
  return MockClient((request) async {
    if (request.url.path.endsWith('/invoices/')) {
      return http.Response(
        json.encode([
          _invoice(1, 'A-1', 'T-0002', '$_y-12-23T08:00:00'),
          _invoice(2, 'A-2', 'T-0001', '$_y-12-23T08:05:00'),
          _invoice(3, 'A-3', 'T-0005', '$_y-09-26T08:54:00'), // wrong clock
          _invoice(4, 'A-4', 'T-0004', '$_y-12-24T07:30:00'),
          _invoice(5, 'A-5', null, '$_y-12-24T09:00:00'),
          _invoice(6, 'A-6', 'T-0010', '$_y-12-24T09:30:00'),
        ]),
        200,
      );
    }
    return http.Response('[]', 200);
  });
}

void main() {
  late LocalDatabaseService db;

  setUp(() async {
    db = LocalDatabaseService(apiClient: ApiClient(baseUrl: 'http://test/api/v1', client: _server()));
    await db.init();
  });

  test('orders are listed with the last order number at the top', () {
    expect(db.getInvoices().map((i) => i.invoiceNumber), ['A-6', 'A-5', 'A-4', 'A-3', 'A-2', 'A-1']);
    expect(db.getInvoicesForSection('A').first.invoiceNumber, 'A-6');
  });

  test('tickets are listed with the last ticket number at the top', () {
    final tickets = db.getInvoices().where((i) => i.ticketNumber != null).toList()..sort(DBInvoice.newestTicketFirst);
    expect(tickets.map((i) => i.ticketNumber), ['T-0010', 'T-0005', 'T-0004', 'T-0002', 'T-0001']);
  });

  test('next order of the next year (section B) goes above section A', () {
    final a = DBInvoice(id: 1, invoiceNumber: 'A-145', section: 'A', subtotal: 0, tax: 0, totalAmount: 0, items: []);
    final b = DBInvoice(id: 2, invoiceNumber: 'B-0', section: 'B', subtotal: 0, tax: 0, totalAmount: 0, items: []);
    expect(([a, b]..sort(DBInvoice.newestOrderFirst)).first.invoiceNumber, 'B-0');
  });

  test('the next ticket number follows the highest one, never a number already given', () {
    // Five tickets, but T-0010 exists: counting them would give T-0006
    expect(db.getNextTicketSequence(), 11);
  });
}
