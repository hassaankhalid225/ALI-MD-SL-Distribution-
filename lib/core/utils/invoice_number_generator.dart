class InvoiceNumberGenerator {
  InvoiceNumberGenerator._();

  /// Generates invoice string in format: <SECTION>-<SEQUENCE> (e.g. A-0, A-1, B-0...)
  /// Each section changes yearly and numbering starts from 0.
  static String generate({
    String section = 'A',
    required int sequence,
  }) {
    final cleanSection = section.trim().toUpperCase().isEmpty ? 'A' : section.trim().toUpperCase();
    return '$cleanSection-$sequence';
  }
}
