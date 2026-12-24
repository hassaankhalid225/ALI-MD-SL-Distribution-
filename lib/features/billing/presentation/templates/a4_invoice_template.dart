import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../settings/data/models/app_settings_model.dart';
import '../../data/models/invoice_model.dart';

/// Credit line printed at the bottom of every invoice and ticket.
const String poweredByText = 'Powered by Switch2iTech';

class A4InvoiceTemplate {
  A4InvoiceTemplate._();

  static Future<pw.Document> build(
    DBInvoice invoice,
    AppSettings settings, [
    PdfPageFormat? pageFormat,
    double? fontSize,
    bool? showDisclaimer,
    double? productFontSize,
    bool? showLogo,
    int copies = 1,
  ]) async {
    final resolvedPageFormat = pageFormat ?? PdfPageFormat.a4;
    final base = fontSize ?? settings.invoiceFontSize;
    final displayDisclaimer = showDisclaimer ?? settings.showInvoiceDisclaimer;
    final prodFont = productFontSize ?? settings.invoiceProductFontSize;
    final displayLogo = showLogo ?? settings.showInvoiceLogo;

    final szTitle = base * 1.6;
    final szHeader = base * 1.05;
    final szBody = base * 0.95;
    final szSmall = base * 0.82;
    final szCredit = (base * 0.7).clamp(5.5, 7.0); // small "Powered by" line
    final szTotalLabel = (prodFont * 1.05).clamp(10.5, 14.5);
    final szTotalVal = (prodFont * 1.25).clamp(12.0, 16.5);

    // Dedicated larger sizes for Products Table rows as requested by client
    final szTableColHeader = (prodFont * 0.92).clamp(9.0, 13.0);
    final szTableProductName = prodFont;
    final szTableProductMeta = prodFont * 0.98;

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
    if (displayLogo) {
      try {
        final data = await rootBundle.load('assets/logo/image.png');
        final bytes = data.buffer.asUint8List();
        logo = pw.MemoryImage(bytes);
      } catch (_) {}
    }

    // One page per copy: printing several copies is then a single print job
    for (var copy = 0; copy < (copies < 1 ? 1 : copies); copy++) {
      pdf.addPage(
        pw.Page(
          pageTheme: pw.PageTheme(
            pageFormat: resolvedPageFormat,
            // Narrow bottom margin: the signature lines sit at the very end of the
            // sheet (about 5 mm from the edge, inside what printers can print)
            // The logo starts just below the strip at the top edge of the sheet
            // that printers cannot print on (about 5 mm), so it is never cut
            margin: const pw.EdgeInsets.only(
              left: 24,
              right: 24,
              top: 18,
              bottom: 14,
            ),
            // Small, in the bottom-right corner of the page, even when the invoice is long
            buildForeground: (pw.Context context) => pw.Align(
              alignment: pw.Alignment.bottomRight,
              child: pw.Text(
                poweredByText,
                style: pw.TextStyle(fontSize: szCredit, color: PdfColors.grey600),
              ),
            ),
          ),
          build: (pw.Context context) {
            final customer = invoice.client;
            final isPending = invoice.status == 'pending';
            final isSpanish = settings.languageCode == 'es';

            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // ====== 1. TOP HEADER & LOGO ======
                if (logo != null)
                  pw.Center(
                    child: pw.Image(logo, height: 78),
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
                pw.SizedBox(height: 4),

                // Full-width horizontal dividing line starting directly beneath the logo
                pw.Container(
                  width: double.infinity,
                  height: 0.8,
                  color: PdfColors.black,
                ),
                pw.SizedBox(height: 3),

                // ====== 2. INVOICE META & CUSTOMER DETAILS BOX ======
                // A table: both halves are as tall as the taller one, the middle line
                // runs from top to bottom, and the box grows with the text (bigger
                // fonts or long addresses are never cut by the bottom line).
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(1),
                    1: pw.FlexColumnWidth(1),
                  },
                  children: [
                    pw.TableRow(
                      verticalAlignment: pw.TableCellVerticalAlignment.top,
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.fromLTRB(6, 5, 6, 8),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                isSpanish ? 'Detalles del Pedido:' : 'Invoice Details:',
                                style: pw.TextStyle(fontSize: szHeader, fontWeight: pw.FontWeight.bold),
                              ),
                              // The order and ticket numbers stay in the program only (shop's request)
                              pw.SizedBox(height: 2),
                              _metaLine('${isSpanish ? "Fecha: " : "Date: "}${DateFormatter.formatDateTime(invoice.issueDate)}', szBody),
                              if (settings.shopNif != null && settings.shopNif!.isNotEmpty) _metaLine(settings.shopNif!, szBody),
                              if (settings.shopAddress != null && settings.shopAddress!.isNotEmpty) _metaLine(settings.shopAddress!, szBody),
                              if (settings.shopContact != null && settings.shopContact!.isNotEmpty) _metaLine(settings.shopContact!, szBody),
                            ],
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.fromLTRB(6, 5, 6, 8),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(isSpanish ? 'Cliente:' : 'Customer:', style: pw.TextStyle(fontSize: szHeader, fontWeight: pw.FontWeight.bold)),
                              pw.SizedBox(height: 2),
                              if (customer != null) ...[
                                _metaLine(customer.name, szBody),
                                if (customer.phoneNumber.isNotEmpty) _metaLine(customer.phoneNumber, szBody),
                                if (customer.streetName.isNotEmpty || customer.streetNumber.isNotEmpty)
                                  _metaLine('${customer.streetName} ${customer.streetNumber}'.trim(), szBody),
                                if (customer.postalCode.isNotEmpty || customer.city.isNotEmpty)
                                  _metaLine('${customer.postalCode} ${customer.city}'.trim(), szBody),
                                if (customer.province.isNotEmpty) _metaLine(customer.province, szBody),
                              ] else
                                _metaLine(isSpanish ? 'Cliente Ocasional' : 'Walk-in Customer', szBody),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),

                // ====== 3. PRODUCTS TABLE ======
                pw.Container(
                  width: double.infinity,
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 0.5),
                  ),
                  child: pw.Table(
                    // Quantity first, product second, and the quantity column only as
                    // wide as its heading (shop's request)
                    columnWidths: {
                      0: const pw.IntrinsicColumnWidth(),
                      1: const pw.FlexColumnWidth(4),
                      2: const pw.FlexColumnWidth(1.2),
                      3: const pw.FlexColumnWidth(1),
                      4: const pw.FlexColumnWidth(1.2),
                    },
                    border: pw.TableBorder.all(color: PdfColors.black, width: 0.4),
                    children: [
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          _buildHeaderCell(isSpanish ? 'Cantidad:' : 'Quantity:', align: pw.Alignment.center, fontSize: szTableColHeader),
                          _buildHeaderCell(isSpanish ? 'Producto:' : 'Product:', fontSize: szTableColHeader),
                          _buildHeaderCell(isSpanish ? 'Precio:' : 'Price:', align: pw.Alignment.centerRight, fontSize: szTableColHeader),
                          _buildHeaderCell(isSpanish ? 'Dto.:' : 'Disc.:', align: pw.Alignment.center, fontSize: szTableColHeader),
                          _buildHeaderCell('Total:', align: pw.Alignment.centerRight, fontSize: szTableColHeader),
                        ],
                      ),
                      ...invoice.items.map((item) {
                        return pw.TableRow(
                          children: [
                            _buildCell('${item.quantity}', align: pw.Alignment.center, fontSize: szTableProductMeta, isBold: false),
                            _buildCell(item.productName, fontSize: szTableProductName, isBold: false),
                            _buildCell(CurrencyFormatter.format(item.unitPrice, symbol: settings.currencySymbol), align: pw.Alignment.centerRight, fontSize: szTableProductMeta, isBold: false),
                            _buildCell(item.discount > 0 ? CurrencyFormatter.format(item.discount, symbol: settings.currencySymbol) : '-', align: pw.Alignment.center, fontSize: szTableProductMeta, isBold: false),
                            _buildCell(CurrencyFormatter.format(item.totalPrice, symbol: settings.currencySymbol), align: pw.Alignment.centerRight, fontSize: szTableProductMeta, isBold: false),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
                pw.SizedBox(height: 4),

                // ====== TOTALS & PAYMENT BREAKDOWN ======
                pw.Container(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.end,
                        children: [
                          pw.Text(
                            'Total:  ',
                            style: pw.TextStyle(fontSize: szTotalLabel, fontWeight: pw.FontWeight.normal),
                          ),
                          pw.Text(
                            CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol),
                            style: pw.TextStyle(fontSize: szTotalVal, fontWeight: pw.FontWeight.normal),
                          ),
                        ],
                      ),
                      if (invoice.paidAmount > 0) ...[
                        pw.SizedBox(height: 2),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.end,
                          children: [
                            pw.Text(
                              isSpanish ? 'Importe Pagado (${invoice.paymentMethod}):  ' : 'Paid Amount (${invoice.paymentMethod}):  ',
                              style: pw.TextStyle(fontSize: szBody, color: PdfColors.grey800),
                            ),
                            pw.Text(
                              CurrencyFormatter.format(invoice.paidAmount, symbol: settings.currencySymbol),
                              style: pw.TextStyle(fontSize: szBody, fontWeight: pw.FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // ====== PREVIOUS PENDING BALANCE & TOTAL OUTSTANDING BOX ======
                if (invoice.client != null && (invoice.previousBalance > 0 || invoice.totalOutstanding > 0 || invoice.balanceDue > 0)) ...[
                  pw.SizedBox(height: 6),
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      border: pw.Border.all(color: PdfColors.black, width: 0.8),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              isSpanish ? 'Saldo Anterior Pendiente:' : 'Previous Pending Balance:',
                              style: pw.TextStyle(fontSize: szSmall, color: PdfColors.grey800),
                            ),
                            pw.SizedBox(height: 2),
                            pw.Text(
                              CurrencyFormatter.format(invoice.previousBalance, symbol: settings.currencySymbol),
                              style: pw.TextStyle(fontSize: szHeader, fontWeight: pw.FontWeight.bold),
                            ),
                          ],
                        ),
                        pw.Container(width: 1, height: 26, color: PdfColors.grey400),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Text(
                              isSpanish ? 'TOTAL PENDIENTE ACUMULADO:' : 'TOTAL OUTSTANDING BALANCE:',
                              style: pw.TextStyle(fontSize: szSmall, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                            ),
                            pw.SizedBox(height: 2),
                            pw.Text(
                              CurrencyFormatter.format(
                                invoice.totalOutstanding > 0
                                    ? invoice.totalOutstanding
                                    : (invoice.previousBalance + invoice.balanceDue),
                                symbol: settings.currencySymbol,
                              ),
                              style: pw.TextStyle(fontSize: szTotalVal, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ] else if (isPending) ...[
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
                          isSpanish ? 'Pago Pendiente: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}' : 'Pending Payment: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                          style: pw.TextStyle(fontSize: szHeader, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 1),
                        pw.Text(
                          isSpanish ? 'Este importe representa el saldo pendiente total' : 'This amount represents the total pending balance',
                          style: pw.TextStyle(fontSize: szSmall, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  ),
                ] else if (invoice.paidAmount >= invoice.totalAmount && invoice.totalAmount > 0 && invoice.previousBalance <= 0) ...[
                  pw.SizedBox(height: 4),
                  pw.Container(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      isSpanish ? 'ESTADO: PAGADO' : 'STATUS: PAID IN FULL',
                      style: pw.TextStyle(fontSize: szSmall, fontWeight: pw.FontWeight.bold, color: PdfColors.green900),
                    ),
                  ),
                ],

                pw.Spacer(),

                // ====== 4. DISCLAIMER & SIGNATURE SECTION (Show Disclaimer Toggle) ======
                if (displayDisclaimer) ...[
                  pw.Text(isSpanish ? 'Empleado: ________________________' : 'Employee: ________________________', style: pw.TextStyle(fontSize: szBody)),
                  pw.SizedBox(height: 5),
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
                          isSpanish ? 'Todos los gastos e impuestos están incluidos en el total.' : 'All expenses and taxes are included in the total.',
                          style: pw.TextStyle(fontSize: szSmall),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          isSpanish
                              ? '- Por favor revise todos los productos antes de firmar. Si falta algo o hay desperfectos, hágalo constar en el albarán. En caso contrario, no nos hacemos responsables.'
                              : '- Please inspect all products carefully before signing. If anything is broken or missing, note it on the receipt. Otherwise, we cannot be held responsible.',
                          style: pw.TextStyle(fontSize: szSmall),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Row(
                        children: [
                          pw.Text(isSpanish ? 'Cliente ' : 'Customer ', style: pw.TextStyle(fontSize: szBody)),
                          pw.Container(width: 110, height: 0.5, color: PdfColors.black),
                        ],
                      ),
                      pw.Row(
                        children: [
                          pw.Text(isSpanish ? 'Reparto ' : 'Delivery ', style: pw.TextStyle(fontSize: szBody)),
                          pw.Container(width: 110, height: 0.5, color: PdfColors.black),
                        ],
                      ),
                      pw.Row(
                        children: [
                          pw.Text(isSpanish ? 'Pagado ' : 'Paid ', style: pw.TextStyle(fontSize: szBody)),
                          pw.Container(width: 110, height: 0.5, color: PdfColors.black),
                        ],
                      ),
                    ],
                  ),
                ],

                // Room for the "Powered by" line drawn in the page foreground
                pw.SizedBox(height: szCredit + 4),
              ],
            );
          },
        ),
      );
    }

    return pdf;
  }

  /// One line of the order or client details, with a little room between lines.
  static pw.Widget _metaLine(String text, double fontSize) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 1.2),
      child: pw.Text(text, style: pw.TextStyle(fontSize: fontSize, lineSpacing: 1.5)),
    );
  }

  static pw.Widget _buildHeaderCell(String text, {pw.Alignment align = pw.Alignment.centerLeft, double fontSize = 9.5}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4.0),
      child: pw.Align(
        alignment: align,
        child: pw.Text(text, style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold)),
      ),
    );
  }

  static pw.Widget _buildCell(
    String text, {
    pw.Alignment align = pw.Alignment.centerLeft,
    double fontSize = 8.5,
    bool isBold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4.5),
      child: pw.Align(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
