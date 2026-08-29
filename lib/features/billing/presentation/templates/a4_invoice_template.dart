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
    pw.Font? ttfBase;
    pw.Font? ttfBold;
    pw.Font? ttfUrdu;
    try {
      ttfBase = await PdfGoogleFonts.robotoRegular();
      ttfBold = await PdfGoogleFonts.robotoBold();
      ttfUrdu = await PdfGoogleFonts.notoSansArabicRegular();
    } catch (_) {}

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
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.only(left: 24, right: 24, top: 12, bottom: 20),
        build: (pw.Context context) {
          final customer = invoice.client;
          final isPending = invoice.status == 'pending';

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // 1. TOP LOGO (Centered at top)
              if (logo != null)
                pw.Align(
                  alignment: pw.Alignment.topCenter,
                  child: pw.Image(logo, height: 95),
                ),
              pw.SizedBox(height: 10),

              // 2. METADATA & ADDRESS DETAILS BOX
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Left Column: Invoice & Store Info
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(7),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Invoice:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            pw.Text('Num.: ${invoice.ticketNumber ?? invoice.invoiceNumber}', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('Date: ${DateFormatter.formatDateTime(invoice.issueDate)}', style: const pw.TextStyle(fontSize: 8)),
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
                        padding: const pw.EdgeInsets.all(7),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Customer:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            if (customer != null) ...[
                              pw.Text(customer.name, style: const pw.TextStyle(fontSize: 8)),
                              if (customer.phoneNumber.isNotEmpty)
                                pw.Text(customer.phoneNumber, style: const pw.TextStyle(fontSize: 8)),
                              if (customer.streetName.isNotEmpty || customer.streetNumber.isNotEmpty)
                                pw.Text('${customer.streetName} ${customer.streetNumber}'.trim(), style: const pw.TextStyle(fontSize: 8)),
                              if (customer.postalCode.isNotEmpty || customer.city.isNotEmpty)
                                pw.Text('${customer.postalCode} ${customer.city}'.trim(), style: const pw.TextStyle(fontSize: 8)),
                              if (customer.province.isNotEmpty)
                                pw.Text(customer.province, style: const pw.TextStyle(fontSize: 8)),
                            ] else
                              pw.Text('Walk-in Customer', style: const pw.TextStyle(fontSize: 8)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 10),

              // 3. PRODUCTS TABLE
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
              pw.Container(
                alignment: pw.Alignment.centerRight,
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Total to pay:  ',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              // Pending Amount Box (if applicable)
              if (isPending)
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(7),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 0.5),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.center,
                        children: [
                          pw.Text(
                            '⚠️ Pending Amount: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'This amount represents the total outstanding balance',
                        style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ),
              pw.SizedBox(height: 8),
              pw.Text('Employee: ________________________', style: const pw.TextStyle(fontSize: 8.5)),

              // 4. DISCLAIMER BOX (Exact 4 lines matching media_1788025333799.png, including Urdu)
              pw.SizedBox(height: 8),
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
                      style: const pw.TextStyle(fontSize: 6.5),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '-Inspeccione todos los productos cuidadosamente antes de firmar. Si algo esta roto o falta, anotelo en el recibo. De lo contrario, no nos hacemos responsables.',
                      style: const pw.TextStyle(fontSize: 6.5),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '-Please inspect all products carefully before signing. If anything is broken or missing, note it on the receipt. Otherwise, we cannot be held responsible',
                      style: const pw.TextStyle(fontSize: 6.5),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'براہ کرم دستخط کرنے سے پہلے تمام مصنوعات کا بغور معائنہ کریں۔ اگر کوئی چیز ٹوٹی یا غائب ہو تو اسے رسید پر نوٹ کریں۔ بصورت دیگر ہم ذمہ دار نہیں ہوں گے۔',
                      style: const pw.TextStyle(fontSize: 7),
                      textDirection: pw.TextDirection.rtl,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // 5. SIGNATURE LINES AT THE BOTTOM
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      pw.Text('Customer ', style: const pw.TextStyle(fontSize: 8.5)),
                      pw.Container(width: 130, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Delivery ', style: const pw.TextStyle(fontSize: 8.5)),
                      pw.Container(width: 130, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Paid ', style: const pw.TextStyle(fontSize: 8.5)),
                      pw.Container(width: 130, height: 0.5, color: PdfColors.black),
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
        child: pw.Text(text, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
      ),
    );
  }

  static pw.Widget _buildCell(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: const pw.TextStyle(fontSize: 8)),
      ),
    );
  }
}
