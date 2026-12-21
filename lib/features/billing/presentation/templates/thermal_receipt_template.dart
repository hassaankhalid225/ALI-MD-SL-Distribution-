import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../settings/data/models/app_settings_model.dart';
import '../../data/models/invoice_model.dart';
import 'a4_invoice_template.dart' show poweredByText;

class ThermalReceiptTemplate {
  ThermalReceiptTemplate._();

  static Future<pw.Document> build(
    DBInvoice invoice,
    AppSettings settings, [
    double? fontSize,
    bool? showDisclaimer,
    bool? showLogo,
    int copies = 1,
  ]) async {
    final pdf = pw.Document();
    final base = fontSize ?? settings.invoiceFontSize;
    final displayDisclaimer = showDisclaimer ?? settings.showInvoiceDisclaimer;
    final displayLogo = showLogo ?? settings.showInvoiceLogo;

    pw.MemoryImage? logo;
    if (displayLogo) {
      try {
        final data = await rootBundle.load('assets/logo/image.png');
        final bytes = data.buffer.asUint8List();
        logo = pw.MemoryImage(bytes);
      } catch (_) {}
    }

    const roll80 = PdfPageFormat(
      80 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 4 * PdfPageFormat.mm,
    );

    // One page per copy: printing several copies is then a single print job
    for (var copy = 0; copy < (copies < 1 ? 1 : copies); copy++) {
      pdf.addPage(
        pw.Page(
          pageFormat: roll80,
          build: (pw.Context context) {
            final isSpanish = settings.languageCode == 'es';

            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // Header
                if (logo != null) ...[
                  pw.Image(logo, height: 40),
                  pw.SizedBox(height: 3),
                ],
                pw.Text(
                  settings.shopName,
                  style: pw.TextStyle(fontSize: base * 1.8, fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.center,
                ),
                if (settings.shopContact != null) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    settings.shopContact!,
                    style: const pw.TextStyle(fontSize: 8),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
                pw.SizedBox(height: 6),
                pw.Text('----------------------------------------', style: const pw.TextStyle(fontSize: 8)),
                pw.SizedBox(height: 6),

                // Meta lines
                pw.Align(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        isSpanish ? 'Pedido: ${invoice.invoiceNumber}' : 'Order: ${invoice.invoiceNumber}',
                        style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                      ),
                      if (invoice.ticketNumber != null)
                        pw.Text(
                          'Ticket: ${invoice.ticketNumber}',
                          style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                        ),
                      pw.Text(
                        '${isSpanish ? "Fecha: " : "Date: "}${DateFormatter.formatDateTime(invoice.issueDate)}',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                      if (invoice.client != null)
                        pw.Text(
                          '${isSpanish ? "Cliente: " : "Customer: "}${invoice.client!.name} (${invoice.client!.phoneNumber})',
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text('----------------------------------------', style: const pw.TextStyle(fontSize: 8)),
                pw.SizedBox(height: 6),

                // Items list
                ...invoice.items.map((item) {
                  return pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 2),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(item.productName, style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              '${item.quantity} x ${CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol)}',
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                            pw.Text(
                              CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol),
                              style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),

                pw.SizedBox(height: 6),
                pw.Text('----------------------------------------', style: const pw.TextStyle(fontSize: 8)),
                pw.SizedBox(height: 6),

                // Summary
                pw.Column(
                  children: [
                    _buildSummaryRow('Subtotal:', CurrencyFormatter.format(invoice.subtotal, symbol: settings.currencySymbol)),
                    _buildSummaryRow(
                      isSpanish ? 'Impuesto (${settings.taxRatePercent}%):' : 'Tax (${settings.taxRatePercent}%):',
                      CurrencyFormatter.format(invoice.tax, symbol: settings.currencySymbol),
                    ),
                    if (invoice.discount > 0)
                      _buildSummaryRow(
                        isSpanish ? 'Descuento:' : 'Discount:',
                        '- ${CurrencyFormatter.format(invoice.discount, symbol: settings.currencySymbol)}',
                      ),
                    pw.SizedBox(height: 4),
                    _buildSummaryRow(
                      'TOTAL:',
                      CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                      isBold: true,
                    ),
                    if (invoice.paidAmount > 0) ...[
                      pw.SizedBox(height: 2),
                      _buildSummaryRow(
                        isSpanish ? 'PAGADO (${invoice.paymentMethod}):' : 'PAID (${invoice.paymentMethod}):',
                        CurrencyFormatter.format(invoice.paidAmount, symbol: settings.currencySymbol),
                      ),
                    ],
                    if (invoice.balanceDue > 0) ...[
                      pw.SizedBox(height: 2),
                      _buildSummaryRow(
                        isSpanish ? 'PENDIENTE ACTUAL:' : 'CURRENT PENDING:',
                        CurrencyFormatter.format(invoice.balanceDue, symbol: settings.currencySymbol),
                        isBold: true,
                      ),
                    ],
                    if (invoice.client != null && (invoice.previousBalance > 0 || invoice.totalOutstanding > 0)) ...[
                      pw.SizedBox(height: 4),
                      _buildSummaryRow(
                        isSpanish ? 'SALDO ANTERIOR:' : 'PREVIOUS BALANCE:',
                        CurrencyFormatter.format(invoice.previousBalance, symbol: settings.currencySymbol),
                      ),
                      _buildSummaryRow(
                        isSpanish ? 'TOTAL PENDIENTE:' : 'TOTAL PENDING:',
                        CurrencyFormatter.format(invoice.totalOutstanding, symbol: settings.currencySymbol),
                        isBold: true,
                      ),
                    ],
                  ],
                ),

                pw.SizedBox(height: 10),
                pw.Text('----------------------------------------', style: const pw.TextStyle(fontSize: 8)),
                pw.SizedBox(height: 8),

                // QR Code
                pw.BarcodeWidget(
                  data: invoice.invoiceNumber,
                  barcode: pw.Barcode.qrCode(),
                  width: 60,
                  height: 60,
                ),
                if (displayDisclaimer) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    isSpanish ? '¡Conserve este ticket como justificante de compra!' : 'Keep this receipt as proof of purchase!',
                    style: pw.TextStyle(fontSize: base * 0.8),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
                // Powered by (always printed)
                pw.SizedBox(height: 6),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    poweredByText,
                    style: pw.TextStyle(fontSize: (base * 0.6).clamp(5.0, 6.5), color: PdfColors.grey600),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    return pdf;
  }

  static pw.Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: isBold ? 10 : 8, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(value, style: pw.TextStyle(fontSize: isBold ? 10 : 8, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ],
    );
  }
}
