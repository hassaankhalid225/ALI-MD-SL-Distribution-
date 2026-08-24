import 'date_formatter.dart';

class InvoiceNumberGenerator {
  InvoiceNumberGenerator._();

  /// Generates invoice string in format: INV-YYYYMMDD-XXXX
  static String generate({required int dailySequence, DateTime? date}) {
    final now = date ?? DateTime.now();
    final dateStr = DateFormatter.formatForInvoice(now);
    final sequenceStr = dailySequence.toString().padLeft(4, '0');
    return 'INV-$dateStr-$sequenceStr';
  }
}
