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
    this.client,
    required this.items,
    this.paidAmount = 0.0,
    this.balanceDue = 0.0,
    this.previousBalance = 0.0,
    this.totalOutstanding = 0.0,
    this.paymentMethod = 'Cash',
  }) : issueDate = issueDate ?? DateTime.now();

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
        client: json['client'] != null ? DBClient.fromJson(json['client'] as Map<String, dynamic>) : null,
        items: (json['items'] as List? ?? [])
            .map((e) => DBInvoiceItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        paidAmount: ((json['paid_amount'] ?? json['paidAmount']) as num?)?.toDouble() ?? 0.0,
        balanceDue: ((json['balance_due'] ?? json['balanceDue']) as num?)?.toDouble() ?? 0.0,
        previousBalance: ((json['previous_balance'] ?? json['previousBalance']) as num?)?.toDouble() ?? 0.0,
        totalOutstanding: ((json['total_outstanding'] ?? json['totalOutstanding']) as num?)?.toDouble() ?? 0.0,
        paymentMethod: (json['payment_method'] ?? json['paymentMethod']) as String? ?? 'Cash',
      );
}
