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

  static Future<pw.Document> build(
    DBInvoice invoice,
    AppSettings settings, [
    PdfPageFormat? pageFormat,
    double? fontSize,
    bool? showDisclaimer,
  ]) async {
    final resolvedPageFormat = pageFormat ?? PdfPageFormat.a4;
    final base = fontSize ?? settings.invoiceFontSize;
    final displayDisclaimer = showDisclaimer ?? settings.showInvoiceDisclaimer;

    final szTitle = base * 1.6;
    final szHeader = base * 1.05;
    final szBody = base * 0.95;
    final szSmall = base * 0.82;
    final szTotalLabel = base * 1.25;
    final szTotalVal = base * 1.45;

    pw.Font? ttfBase;
    pw.Font? ttfBold;
    pw.Font? ttfUrdu;

    try {
      ttfBase = await PdfGoogleFonts.robotoRegular();
      ttfBold = await PdfGoogleFonts.robotoBold();
    } catch (_) {}

    try {
      final fontData = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
      ttfUrdu = pw.Font.ttf(fontData.buffer.asByteData());
    } catch (_) {
      try {
        ttfUrdu = await PdfGoogleFonts.amiriRegular();
      } catch (_) {}
    }

    final theme = pw.ThemeData.withFont(
      base: ttfBase ?? pw.Font.helvetica(),
      bold: ttfBold ?? pw.Font.helveticaBold(),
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
        pageFormat: resolvedPageFormat,
        margin: pw.EdgeInsets.only(
          left: 24,
          right: 24,
          top: 12,
          bottom: resolvedPageFormat.marginBottom + 6,
        ),
        build: (pw.Context context) {
          final customer = invoice.client;
          final isPending = invoice.status == 'pending';

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ====== 1. TOP HEADER & LOGO ======
              if (logo != null)
                pw.Center(
                  child: pw.Image(logo, height: 90),
                )
              else ...[
                pw.Center(
                  child: pw.Text(
                    settings.shopName,
                    style: pw.TextStyle(fontSize: szTitle, fontWeight: pw.FontWeight.bold),
                  ),
                ),
                if ((settings.shopSubtitle ?? '').isNotEmpty)
                  pw.Center(
                    child: pw.Text(
                      settings.shopSubtitle!,
                      style: pw.TextStyle(fontSize: szSmall, color: PdfColors.grey700),
                    ),
                  ),
              ],
              pw.SizedBox(height: 3),

              // Full-width horizontal dividing line starting directly beneath the logo
              pw.Container(
                width: double.infinity,
                height: 0.8,
                color: PdfColors.black,
              ),
              pw.SizedBox(height: 4),

              // ====== 2. INVOICE META & CUSTOMER DETAILS BOX ======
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
                        padding: const pw.EdgeInsets.all(5),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Invoice Details:',
                              style: pw.TextStyle(fontSize: szHeader, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.SizedBox(height: 2),
                            pw.Row(
                              children: [
                                pw.Text(
                                  'Invoice No: ',
                                  style: pw.TextStyle(fontSize: szBody, fontWeight: pw.FontWeight.bold),
                                ),
                                pw.Text(
                                  invoice.invoiceNumber,
                                  style: pw.TextStyle(fontSize: szBody, fontWeight: pw.FontWeight.bold),
                                ),
                              ],
                            ),
                            if (invoice.ticketNumber != null) ...[
                              pw.SizedBox(height: 1),
                              pw.Row(
                                children: [
                                  pw.Text(
                                    'Ticket No: ',
                                    style: pw.TextStyle(fontSize: szBody, fontWeight: pw.FontWeight.bold),
                                  ),
                                  pw.Text(
                                    invoice.ticketNumber!,
                                    style: pw.TextStyle(fontSize: szBody, fontWeight: pw.FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                            pw.SizedBox(height: 1),
                            pw.Text(
                              'Date: ${DateFormatter.formatDateTime(invoice.issueDate)}',
                              style: pw.TextStyle(fontSize: szBody),
                            ),
                            if (settings.shopNif != null && settings.shopNif!.isNotEmpty)
                              pw.Text(settings.shopNif!, style: pw.TextStyle(fontSize: szBody)),
                            if (settings.shopAddress != null && settings.shopAddress!.isNotEmpty)
                              pw.Text(settings.shopAddress!, style: pw.TextStyle(fontSize: szBody)),
                            if (settings.shopContact != null && settings.shopContact!.isNotEmpty)
                              pw.Text(settings.shopContact!, style: pw.TextStyle(fontSize: szBody)),
                          ],
                        ),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Customer:', style: pw.TextStyle(fontSize: szHeader, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 1),
                            if (customer != null) ...[
                              pw.Text(customer.name, style: pw.TextStyle(fontSize: szBody, fontWeight: pw.FontWeight.bold)),
                              if (customer.phoneNumber.isNotEmpty)
                                pw.Text(customer.phoneNumber, style: pw.TextStyle(fontSize: szBody)),
                              if (customer.streetName.isNotEmpty || customer.streetNumber.isNotEmpty)
                                pw.Text('${customer.streetName} ${customer.streetNumber}'.trim(), style: pw.TextStyle(fontSize: szBody)),
                              if (customer.postalCode.isNotEmpty || customer.city.isNotEmpty)
                                pw.Text('${customer.postalCode} ${customer.city}'.trim(), style: pw.TextStyle(fontSize: szBody)),
                              if (customer.province.isNotEmpty)
                                pw.Text(customer.province, style: pw.TextStyle(fontSize: szBody)),
                            ] else
                              pw.Text('Walk-in Customer', style: pw.TextStyle(fontSize: szBody)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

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
                        _buildHeaderCell('Product:', fontSize: szHeader),
                        _buildHeaderCell('Quantity:', align: pw.Alignment.center, fontSize: szHeader),
                        _buildHeaderCell('Price:', align: pw.Alignment.centerRight, fontSize: szHeader),
                        _buildHeaderCell('Disc.:', align: pw.Alignment.center, fontSize: szHeader),
                        _buildHeaderCell('Total:', align: pw.Alignment.centerRight, fontSize: szHeader),
                      ],
                    ),
                    ...invoice.items.map((item) {
                      return pw.TableRow(
                        children: [
                          _buildCell(item.productName, fontSize: szBody),
                          _buildCell('${item.quantity}', align: pw.Alignment.center, fontSize: szBody),
                          _buildCell(CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol), align: pw.Alignment.centerRight, fontSize: szBody),
                          _buildCell(item.discount > 0 ? CurrencyFormatter.format(item.discount, symbol: settings.currencySymbol) : '-', align: pw.Alignment.center, fontSize: szBody),
                          _buildCell(CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol), align: pw.Alignment.centerRight, fontSize: szBody),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    'Total to pay:  ',
                    style: pw.TextStyle(fontSize: szTotalLabel, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                    style: pw.TextStyle(fontSize: szTotalVal, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),

              if (isPending) ...[
                pw.SizedBox(height: 4),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(5),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 0.5),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'Pending Payment: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                        style: pw.TextStyle(fontSize: szHeader, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 1),
                      pw.Text(
                        'This amount represents the total pending balance',
                        style: pw.TextStyle(fontSize: szSmall, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ),
              ],

              pw.Spacer(),

              pw.Text('Employee: ________________________', style: pw.TextStyle(fontSize: szBody)),
              pw.SizedBox(height: 5),

              // ====== 4. DISCLAIMER BOX (Show Disclaimer Toggle) ======
              if (displayDisclaimer) ...[
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(5),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 0.5),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'All expenses and taxes are included in the total.',
                        style: pw.TextStyle(fontSize: szSmall),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        '- Please inspect all products carefully before signing. If anything is broken or missing, note it on the receipt. Otherwise, we cannot be held responsible.',
                        style: pw.TextStyle(fontSize: szSmall),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 8),
              ],

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      pw.Text('Customer ', style: pw.TextStyle(fontSize: szBody)),
                      pw.Container(width: 110, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Delivery ', style: pw.TextStyle(fontSize: szBody)),
                      pw.Container(width: 110, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Paid ', style: pw.TextStyle(fontSize: szBody)),
                      pw.Container(width: 110, height: 0.5, color: PdfColors.black),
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

  static pw.Widget _buildHeaderCell(String text, {pw.Alignment align = pw.Alignment.centerLeft, double fontSize = 9.0}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold)),
      ),
    );
  }

  static pw.Widget _buildCell(String text, {pw.Alignment align = pw.Alignment.centerLeft, double fontSize = 8.5}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: pw.TextStyle(fontSize: fontSize)),
      ),
    );
  }
}
