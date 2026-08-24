import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../settings/data/models/app_settings_model.dart';
import '../../data/models/invoice_model.dart';

class A4InvoiceTemplate {
  A4InvoiceTemplate._();

  static Future<pw.Document> build(DBInvoice invoice, AppSettings settings) async {
    final pdf = pw.Document();

    pw.MemoryImage? logo;
    try {
      final data = await rootBundle.load('assets/logo/image.png');
      final bytes = data.buffer.asUint8List();
      logo = pw.MemoryImage(bytes);
    } catch (_) {}

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 30),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // === SECTION 1: LOGO + BUSINESS NAME (centered) ===
              pw.Center(
                child: pw.Column(
                  children: [
                    if (logo != null) pw.Image(logo, height: 60, width: 60),
                    if (logo != null) pw.SizedBox(height: 8),
                    pw.Text(
                      settings.shopName,
                      style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                    ),
                    if (settings.shopSubtitle != null && settings.shopSubtitle!.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        settings.shopSubtitle!,
                        style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // === SECTION 2: INVOICE (left) + CUSTOMER (right) bordered ===
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Invoice:', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 4),
                            pw.Text('Num.: ${invoice.invoiceNumber}', style: const pw.TextStyle(fontSize: 9)),
                            pw.Text('Date: ${DateFormatter.formatDateTime(invoice.issueDate)}', style: const pw.TextStyle(fontSize: 9)),
                            if (settings.shopNif != null && settings.shopNif!.isNotEmpty)
                              pw.Text(settings.shopNif!, style: const pw.TextStyle(fontSize: 9)),
                            if (settings.shopAddress != null && settings.shopAddress!.isNotEmpty)
                              pw.Text(settings.shopAddress!, style: const pw.TextStyle(fontSize: 9)),
                            if (settings.shopContact != null && settings.shopContact!.isNotEmpty)
                              pw.Text(settings.shopContact!, style: const pw.TextStyle(fontSize: 9)),
                          ],
                        ),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Customer:', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              invoice.client?.name ?? 'Walk-in Customer',
                              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                            ),
                            if (invoice.client?.phoneNumber != null)
                              pw.Text(invoice.client!.phoneNumber, style: const pw.TextStyle(fontSize: 9)),
                            if (invoice.client?.address != null)
                              pw.Text(invoice.client!.address!, style: const pw.TextStyle(fontSize: 9)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // === SECTION 3: PRODUCT TABLE (full width) ===
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
                columnWidths: {
                  0: const pw.FlexColumnWidth(4),
                  1: const pw.FlexColumnWidth(1),
                  2: const pw.FlexColumnWidth(1.2),
                  3: const pw.FlexColumnWidth(1),
                  4: const pw.FlexColumnWidth(1.2),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _buildHeaderCell('Product'),
                      _buildHeaderCell('Quantity', align: pw.Alignment.center),
                      _buildHeaderCell('Price', align: pw.Alignment.centerRight),
                      _buildHeaderCell('Disc.', align: pw.Alignment.center),
                      _buildHeaderCell('Total', align: pw.Alignment.centerRight),
                    ],
                  ),
                  ...invoice.items.map((item) {
                    return pw.TableRow(
                      children: [
                        _buildCell(item.productName),
                        _buildCell('${item.quantity}', align: pw.Alignment.center),
                        _buildCell(CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol), align: pw.Alignment.centerRight),
                        _buildCell(item.discount > 0 ? CurrencyFormatter.format(item.discount, symbol: settings.currencySymbol) : '-', align: pw.Alignment.center),
                        _buildCell(CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol), align: pw.Alignment.centerRight),
                      ],
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 6),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    'Total to pay: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // === SECTION 4: PENDING AMOUNT BOX ===
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Pending Amount: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'This amount represents the total outstanding balance',
                      style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // === SECTION 5: EMPLOYEE ===
              pw.Text('Employee: _________________________', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 10),

              // === SECTION 6: DISCLAIMER BOX ===
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('DISCLAIMER', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'The products sold are subject to the general conditions of sale. '
                      'Any claim must be made within 7 days of receipt. '
                      'Returns are accepted only for defective products with the original receipt.',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Los productos vendidos estan sujetos a las condiciones generales de venta. '
                      'Cualquier reclamacion debe realizarse dentro de los 7 dias posteriores a la recepcion. '
                      'Las devoluciones solo se aceptan para productos defectuosos con el recibo original.',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'The products sold are subject to the general conditions of sale. '
                      'Any claim must be made within 7 days of receipt. '
                      'Returns are accepted only for defective products with the original receipt.',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'فروخت شدہ مصنوعات فروخت کی عمومی شرائط کے تابع ہیں۔ '
                      'کوئی بھی دعویٰ رسید کے 7 دن کے اندر کیا جانا چاہیے۔ '
                      'واپسی صرف اصل رسید کے ساتھ معیوب مصنوعات کے لیے قبول کی جاتی ہے۔',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // === SECTION 7: SIGNATURES ===
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Customer', style: pw.TextStyle(fontSize: 9)),
                        pw.SizedBox(height: 4),
                        pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Delivery', style: pw.TextStyle(fontSize: 9)),
                        pw.SizedBox(height: 4),
                        pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Paid', style: pw.TextStyle(fontSize: 9)),
                        pw.SizedBox(height: 4),
                        pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  static pw.Widget _buildHeaderCell(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
      ),
    );
  }

  static pw.Widget _buildCell(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: const pw.TextStyle(fontSize: 9)),
      ),
    );
  }
}
