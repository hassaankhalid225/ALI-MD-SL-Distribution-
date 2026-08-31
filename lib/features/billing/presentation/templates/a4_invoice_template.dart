import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../settings/data/models/app_settings_model.dart';
import '../../data/models/invoice_model.dart';

class A4InvoiceTemplate {
  A4InvoiceTemplate._();

  static Future<pw.Document> build(DBInvoice invoice, AppSettings settings) async {
    final ttfBase = await _loadFont('assets/fonts/Roboto-Regular.ttf', PdfGoogleFonts.robotoRegular);
    final ttfBold = await _loadFont('assets/fonts/Roboto-Bold.ttf', PdfGoogleFonts.robotoBold);
    pw.Font? ttfUrdu;
    try {
      final fontData = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
      ttfUrdu = pw.Font.ttf(fontData.buffer.asByteData());
    } catch (_) {
      try {
        ttfUrdu = await PdfGoogleFonts.amiriRegular();
      } catch (_) {}
    }

    final theme = pw.ThemeData.withFont(
      base: ttfBase,
      bold: ttfBold,
      fontFallback: [if (ttfUrdu != null) ttfUrdu],
    );

    final pdf = pw.Document(theme: theme);

    pw.MemoryImage? logo;
    try {
      final data = await rootBundle.load('assets/logo/image.png');
      final bytes = data.buffer.asUint8List();
      logo = pw.MemoryImage(bytes);
    } catch (_) {}

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.only(left: 24, right: 24, top: 12, bottom: 16),
        build: (pw.Context context) {
          final customer = invoice.client;
          final isPending = invoice.status == 'pending';

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ====== 1. TOP CENTERED LOGO ======
              pw.Center(
                child: logo != null
                    ? pw.Image(logo, height: 85)
                    : pw.Text(
                        settings.shopName,
                        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                      ),
              ),
              pw.SizedBox(height: 6),

              // Full-width horizontal dividing line under logo
              pw.Container(
                width: double.infinity,
                height: 0.8,
                color: PdfColors.black,
              ),
              pw.SizedBox(height: 8),

              // ====== 2. INVOICE META & CUSTOMER DETAILS BOX ======
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Left Column: Invoice Metadata
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(6),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Invoice:',
                              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.SizedBox(height: 2),
                            pw.Text(
                              'Num.: ${invoice.ticketNumber ?? invoice.invoiceNumber}',
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                            pw.Text(
                              'Date: ${DateFormatter.formatDateTime(invoice.issueDate)}',
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                            if (settings.shopNif != null && settings.shopNif!.isNotEmpty)
                              pw.Text(settings.shopNif!, style: const pw.TextStyle(fontSize: 8)),
                            if (settings.shopAddress != null && settings.shopAddress!.isNotEmpty)
                              pw.Text(settings.shopAddress!, style: const pw.TextStyle(fontSize: 8)),
                            if (settings.shopContact != null && settings.shopContact!.isNotEmpty)
                              pw.Text(settings.shopContact!, style: const pw.TextStyle(fontSize: 8)),
                          ],
                        ),
                      ),
                    ),
                    // Right Column: Customer Info
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Customer:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 2),
                            if (customer != null) ...[
                              pw.Text(customer.name, style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                              if (customer.phoneNumber.isNotEmpty)
                                pw.Text(customer.phoneNumber, style: const pw.TextStyle(fontSize: 8.5)),
                              if (customer.streetName.isNotEmpty || customer.streetNumber.isNotEmpty)
                                pw.Text('${customer.streetName} ${customer.streetNumber}'.trim(), style: const pw.TextStyle(fontSize: 8.5)),
                              if (customer.postalCode.isNotEmpty || customer.city.isNotEmpty)
                                pw.Text('${customer.postalCode} ${customer.city}'.trim(), style: const pw.TextStyle(fontSize: 8.5)),
                              if (customer.province.isNotEmpty)
                                pw.Text(customer.province, style: const pw.TextStyle(fontSize: 8.5)),
                            ] else
                              pw.Text('Walk-in Customer', style: const pw.TextStyle(fontSize: 8.5)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),

              // ====== 3. PRODUCTS TABLE ======
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Table(
                  columnWidths: {
                    0: const pw.FlexColumnWidth(4),
                    1: const pw.FlexColumnWidth(1.2),
                    2: const pw.FlexColumnWidth(1.2),
                    3: const pw.FlexColumnWidth(1),
                    4: const pw.FlexColumnWidth(1.2),
                  },
                  border: pw.TableBorder.all(color: PdfColors.black, width: 0.4),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        _buildHeaderCell('Product:'),
                        _buildHeaderCell('Quantity:', align: pw.Alignment.center),
                        _buildHeaderCell('Price:', align: pw.Alignment.centerRight),
                        _buildHeaderCell('Disc.:', align: pw.Alignment.center),
                        _buildHeaderCell('Total:', align: pw.Alignment.centerRight),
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
              ),
              pw.SizedBox(height: 4),

              // Total to pay row
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    'Total to pay:  ',
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),

              // Pending Amount Box (if applicable)
              if (isPending) ...[
                pw.SizedBox(height: 6),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(6),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 0.5),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'Pendiente de Pago: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Este importe representa el saldo total pendiente',
                        style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ),
              ],

              // ====== 4. BOTTOM FOOTER SECTION (GROUPED TOGETHER) ======
              // Spacer pushes Employee, Terms Box, and Signatures to the page bottom
              pw.Spacer(),

              // Employee line
              pw.Text('Employee: ________________________', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 6),

              // Multi-language terms/disclaimer box (Spanish, English, Urdu)
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'All expenses and taxes are included in the total.',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '-Inspeccione todos los productos cuidadosamente antes de firmar. Si algo esta roto o falta, anotelo en el recibo. De lo contrario, no nos hacemos responsables.',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '-Please inspect all products carefully before signing. If anything is broken or missing, note it on the receipt. Otherwise, we cannot be held responsible',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'براہ کرم دستخط کرنے سے پہلے تمام مصنوعات کا بغور معائنہ کریں۔ اگر کوئی چیز ٹوٹی یا غائب ہو تو اسے رسید پر نوٹ کریں۔ بصورت دیگر ہم ذمہ دار نہیں ہوں گے۔',
                      style: pw.TextStyle(font: ttfUrdu, fontSize: 8),
                      textDirection: pw.TextDirection.rtl,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),

              // Signature lines (Customer, Delivery, Paid)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      pw.Text('Customer ', style: const pw.TextStyle(fontSize: 9)),
                      pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Delivery ', style: const pw.TextStyle(fontSize: 9)),
                      pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Paid ', style: const pw.TextStyle(fontSize: 9)),
                      pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                    ],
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
      padding: const pw.EdgeInsets.all(5),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
      ),
    );
  }

  static pw.Widget _buildCell(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: const pw.TextStyle(fontSize: 9)),
      ),
    );
  }

  /// Tries to load a font from local assets first (consistent across
  /// mobile/web), then falls back to a network-loaded Google font.
  static Future<pw.Font> _loadFont(
    String assetPath,
    Future<pw.Font> Function() googleLoader,
  ) async {
    try {
      final data = await rootBundle.load(assetPath);
      return pw.Font.ttf(data.buffer.asByteData());
    } catch (_) {
      try {
        return await googleLoader();
      } catch (_) {
        return pw.Font.helvetica();
      }
    }
  }
}
