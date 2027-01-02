import 'package:ali_pos_app/features/client/data/models/client_model.dart';
import 'invoice_item_model.dart';

class DBInvoice {
  int id;
  String invoiceNumber;
  String section; // e.g. "A" - "Z"
  int sectionSequence; // sequence within section, starts from 0
  DateTime issueDate;
  double subtotal;
  double discount;
  double tax;
  double totalAmount;
  String templateStyle; // "classic" or "thermal"
  String status; // "pending" or "completed"
  String? ticketNumber; // Final ticket number when order is completed
  /// When the ticket was given (the order was finalized). Tickets start again
  /// at T-0001 every year of this date; the server sets it.
  DateTime? ticketDate;
  DBClient? client;
  List<DBInvoiceItem> items;
  double paidAmount;
  double balanceDue;
  double previousBalance;
  double totalOutstanding;
  String paymentMethod;

  DBInvoice({
    required this.id,
    required this.invoiceNumber,
    this.section = 'A',
    this.sectionSequence = 0,
    DateTime? issueDate,
    required this.subtotal,
    this.discount = 0.0,
    required this.tax,
    required this.totalAmount,
    this.templateStyle = 'classic',
    this.status = 'pending',
    this.ticketNumber,
    this.ticketDate,
    this.client,
    required this.items,
    this.paidAmount = 0.0,
    this.balanceDue = 0.0,
    this.previousBalance = 0.0,
    this.totalOutstanding = 0.0,
    this.paymentMethod = 'Cash',
  }) : issueDate = issueDate ?? DateTime.now();

  /// The products in the order they were added to the sale: the server gives
  /// each line an increasing id, but may send the lines in any order.
  static List<DBInvoiceItem> _itemsInOrderAdded(List<dynamic> lines) {
    final maps = lines.cast<Map<String, dynamic>>().toList();
    if (maps.every((line) => line['id'] is num)) {
      maps.sort((a, b) => (a['id'] as num).compareTo(b['id'] as num));
    }
    return maps.map(DBInvoiceItem.fromJson).toList();
  }

  /// The number at the end of a code such as "A-12" or "T-0012" (null if none).
  static int? _trailingNumber(String? code) {
    if (code == null) return null;
    final match = RegExp(r'(\d+)\s*$').firstMatch(code);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  /// Order number within its section: 12 for "A-12".
  int get orderSequence => _trailingNumber(invoiceNumber) ?? sectionSequence;

  /// Ticket number as a number: 12 for "T-0012"; null while the order is pending.
  int? get ticketSequence => _trailingNumber(ticketNumber);

  String get _sectionLetter {
    final fromField = section.trim().toUpperCase();
    if (fromField.isNotEmpty) return fromField;
    final dash = invoiceNumber.indexOf('-');
    return dash > 0 ? invoiceNumber.substring(0, dash).toUpperCase() : '';
  }

  /// Newest order first: by section (B, the next year, before A), then by order
  /// number, so the list follows the numbers even when a computer's clock is wrong.
  static int newestOrderFirst(DBInvoice a, DBInvoice b) {
    final bySection = b._sectionLetter.compareTo(a._sectionLetter);
    if (bySection != 0) return bySection;
    final byNumber = b.orderSequence.compareTo(a.orderSequence);
    if (byNumber != 0) return byNumber;
    return b.issueDate.compareTo(a.issueDate);
  }

  /// The year the ticket counts in: the day it was given (older tickets have
  /// no ticket date, then the order's date).
  int get ticketYear => (ticketDate ?? issueDate).year;

  /// Newest ticket first: this year's tickets, the last number at the top, then
  /// last year's; orders without a ticket go after them, newest order first.
  static int newestTicketFirst(DBInvoice a, DBInvoice b) {
    final ta = a.ticketSequence;
    final tb = b.ticketSequence;
    if (ta != null && tb != null && a.ticketYear != b.ticketYear) return b.ticketYear.compareTo(a.ticketYear);
    if (ta != null && tb != null && ta != tb) return tb.compareTo(ta);
    if (ta != null && tb == null) return -1;
    if (ta == null && tb != null) return 1;
    return newestOrderFirst(a, b);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'invoiceNumber': invoiceNumber,
        'section': section,
        'sectionSequence': sectionSequence,
        'issueDate': issueDate.toIso8601String(),
        'subtotal': subtotal,
        'discount': discount,
        'tax': tax,
        'totalAmount': totalAmount,
        'templateStyle': templateStyle,
        'status': status,
        'ticketNumber': ticketNumber,
        'ticketDate': ticketDate?.toIso8601String(),
        'client': client?.toJson(),
        'items': items.map((e) => e.toJson()).toList(),
        'paidAmount': paidAmount,
        'balanceDue': balanceDue,
        'previousBalance': previousBalance,
        'totalOutstanding': totalOutstanding,
        'paymentMethod': paymentMethod,
      };

  Map<String, dynamic> toBackendJson() => {
        'invoice_number': invoiceNumber,
        'section': section,
        'section_sequence': sectionSequence,
        'issue_date': issueDate.toIso8601String(),
        'subtotal': subtotal,
        'discount': discount,
        'tax': tax,
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'balance_due': balanceDue,
        'previous_balance': previousBalance,
        'total_outstanding': totalOutstanding,
        'payment_method': paymentMethod,
        'template_style': templateStyle,
        'status': status,
        'ticket_number': ticketNumber,
        'client_id': client?.id,
        'items': items.map((e) => e.toBackendJson()).toList(),
      };

  factory DBInvoice.fromJson(Map<String, dynamic> json) => DBInvoice(
        id: json['id'] as int? ?? 0,
        invoiceNumber: (json['invoice_number'] ?? json['invoiceNumber']) as String? ?? '',
        section: json['section'] as String? ?? 'A',
        sectionSequence: ((json['section_sequence'] ?? json['sectionSequence']) as num?)?.toInt() ?? 0,
        issueDate: json['issue_date'] != null
            ? DateTime.tryParse(json['issue_date'].toString()) ?? DateTime.now()
            : (json['issueDate'] != null
                ? DateTime.tryParse(json['issueDate'].toString()) ?? DateTime.now()
                : DateTime.now()),
        subtotal: ((json['subtotal']) as num?)?.toDouble() ?? 0.0,
        discount: ((json['discount']) as num?)?.toDouble() ?? 0.0,
        tax: ((json['tax']) as num?)?.toDouble() ?? 0.0,
        totalAmount: ((json['total_amount'] ?? json['totalAmount']) as num?)?.toDouble() ?? 0.0,
        templateStyle: (json['template_style'] ?? json['templateStyle']) as String? ?? 'classic',
        status: json['status'] as String? ?? 'completed',
        ticketNumber: (json['ticket_number'] ?? json['ticketNumber']) as String?,
        ticketDate: DateTime.tryParse((json['ticket_date'] ?? json['ticketDate'] ?? '').toString()),
        client: json['client'] != null ? DBClient.fromJson(json['client'] as Map<String, dynamic>) : null,
        items: _itemsInOrderAdded(json['items'] as List? ?? []),
        paidAmount: ((json['paid_amount'] ?? json['paidAmount']) as num?)?.toDouble() ?? 0.0,
        balanceDue: ((json['balance_due'] ?? json['balanceDue']) as num?)?.toDouble() ?? 0.0,
        previousBalance: ((json['previous_balance'] ?? json['previousBalance']) as num?)?.toDouble() ?? 0.0,
        totalOutstanding: ((json['total_outstanding'] ?? json['totalOutstanding']) as num?)?.toDouble() ?? 0.0,
        paymentMethod: (json['payment_method'] ?? json['paymentMethod']) as String? ?? 'Cash',
      );
}
