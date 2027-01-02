import 'dart:convert';

import 'package:ali_pos_app/core/database/isar_service.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:ali_pos_app/features/billing/data/models/invoice_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _thisYear = DateTime.now().year;
final _lastYear = _thisYear - 1;

Map<String, dynamic> _invoice(int id, String number, String? ticket, String issued, {String? ticketDate}) => {
      'id': id,
      'invoice_number': number,
      'ticket_number': ticket,
      'ticket_date': ticketDate,
      'status': ticket == null ? 'pending' : 'completed',
      'issue_date': issued,
      'subtotal': 1.0,
      'tax': 0.0,
      'total_amount': 1.0,
      'items': [],
    };

/// Last year ended at T-0285 (the old tickets have no ticket date); this
/// year: a new order and an order of 31 December finalized on 1 January.
MockClient _server() => MockClient((request) async {
      if (request.url.path.endsWith('/invoices/')) {
        return http.Response(
          json.encode([
            _invoice(1, 'A-300', 'T-0284', '$_lastYear-12-31T17:21:00'),
            _invoice(2, 'A-301', 'T-0285', '$_lastYear-12-31T17:52:00'),
            _invoice(3, 'B-0', 'T-0001', '$_thisYear-01-01T07:47:00', ticketDate: '$_thisYear-01-01T07:47:00'),
            _invoice(4, 'A-305', 'T-0002', '$_lastYear-12-31T19:02:00', ticketDate: '$_thisYear-01-01T08:10:00'),
            _invoice(5, 'B-1', null, '$_thisYear-01-01T09:00:00'),
          ]),
          200,
        );
      }
      return http.Response('[]', 200);
    });

void main() {
  late LocalDatabaseService db;

  setUp(() async {
    db = LocalDatabaseService(apiClient: ApiClient(baseUrl: 'http://test/api/v1', client: _server()));
    await db.init();
  });

  test('a ticket counts in the year it was given, not the year of the order', () {
    final a305 = db.getInvoices().firstWhere((i) => i.invoiceNumber == 'A-305');
    expect(a305.ticketYear, _thisYear);
    final a301 = db.getInvoices().firstWhere((i) => i.invoiceNumber == 'A-301');
    expect(a301.ticketYear, _lastYear);
  });

  test('the next ticket follows this year\'s tickets only', () {
    expect(db.getNextTicketSequence(), 3);
  });

  test('this year\'s tickets are listed above last year\'s', () {
    final tickets = db.getInvoices().where((i) => i.ticketNumber != null).toList()..sort(DBInvoice.newestTicketFirst);
    expect(tickets.map((i) => i.ticketNumber), ['T-0002', 'T-0001', 'T-0285', 'T-0284']);
  });
}
