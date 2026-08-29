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
    try {
      ttfBase = await PdfGoogleFonts.robotoRegular();
      ttfBold = await PdfGoogleFonts.robotoBold();
    } catch (_) {}

    final theme = (ttfBase != null && ttfBold != null)
        ? pw.ThemeData.withFont(base: ttfBase, bold: ttfBold)
        : pw.ThemeData.base();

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
        margin: const pw.EdgeInsets.only(left: 24, right: 24, top: 10, bottom: 20),
        build: (pw.Context context) {
          final customer = invoice.client;
          final isPending = invoice.status == 'pending';
          final documentTitle = isPending ? 'ALBARÁN (PENDIENTE)' : 'ALBARÁN / FACTURA';

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // 1. TOP LOGO (Bigger, attached cleanly to top of page)
              if (logo != null)
                pw.Align(
                  alignment: pw.Alignment.topCenter,
                  child: pw.Image(logo, height: 105),
                ),
              pw.SizedBox(height: 6),

              // 2. METADATA & ADDRESS DETAILS BOX (Attached close to logo)
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Left Column: Seller / Store Details
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(7),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('$documentTitle:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            pw.Text('Núm.: ${invoice.ticketNumber ?? invoice.invoiceNumber}', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('Fecha: ${DateFormatter.formatDateTime(invoice.issueDate)}', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text(settings.shopName, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                            if (settings.shopNif != null && settings.shopNif!.isNotEmpty)
                              pw.Text('NIF/CIF: ${settings.shopNif}', style: const pw.TextStyle(fontSize: 8)),
                            if (settings.shopAddress != null && settings.shopAddress!.isNotEmpty)
                              pw.Text(settings.shopAddress!, style: const pw.TextStyle(fontSize: 8)),
                            if (settings.shopContact != null && settings.shopContact!.isNotEmpty)
                              pw.Text('Tel.: ${settings.shopContact}', style: const pw.TextStyle(fontSize: 8)),
                          ],
                        ),
                      ),
                    ),

                    // Right Column: Customer Details & Delivery Address
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(7),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Cliente / Entrega:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            pw.Text(customer?.name ?? 'Cliente General', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            if (customer?.phoneNumber != null && customer!.phoneNumber.isNotEmpty)
                              pw.Text('Teléfono: ${customer.phoneNumber}', style: const pw.TextStyle(fontSize: 8)),
                            if (customer != null) ...[
                              if (customer.streetName.isNotEmpty || customer.streetNumber.isNotEmpty)
                                pw.Text('Calle / Nº: ${customer.streetName} ${customer.streetNumber}'.trim(), style: const pw.TextStyle(fontSize: 8)),
                              if (customer.postalCode.isNotEmpty || customer.city.isNotEmpty)
                                pw.Text('C.P. / Ciudad: ${customer.postalCode} ${customer.city}'.trim(), style: const pw.TextStyle(fontSize: 8)),
                              if (customer.province.isNotEmpty)
                                pw.Text('Provincia: ${customer.province}', style: const pw.TextStyle(fontSize: 8)),
                              if (customer.cnic != null && customer.cnic!.isNotEmpty)
                                pw.Text('NIF/CIF: ${customer.cnic}', style: const pw.TextStyle(fontSize: 8)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 10),

              // 3. PRODUCTS TABLE (Directly below metadata box)
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Table(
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
                        _buildHeaderCell('Producto'),
                        _buildHeaderCell('Cant.', align: pw.Alignment.center),
                        _buildHeaderCell('Precio', align: pw.Alignment.centerRight),
                        _buildHeaderCell('Dto.', align: pw.Alignment.center),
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
              ),
              pw.SizedBox(height: 6),

              // Total to Pay
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    'Total a pagar: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),

              // Pending Amount Box (if applicable)
              if (isPending)
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(6),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 0.5),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'Cantidad Pendiente: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Este importe representa el saldo total pendiente.',
                        style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ),
              pw.SizedBox(height: 6),
              pw.Text('Empleado: ________________________', style: const pw.TextStyle(fontSize: 8)),

              // 4. SPACER (Pushes Disclaimer and Signatures cleanly to bottom of page)
              pw.Spacer(),

              // 5. DISCLAIMER BOX (Max 2 lines, English + Spanish, NO BARCODE)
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
                      'DISCLAIMER / AVISO LEGAL',
                      style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'The products sold are subject to the general conditions of sale. Any claim must be made within 7 days of receipt. Returns are accepted only for defective products with the original receipt.',
                      style: const pw.TextStyle(fontSize: 6.5),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Los productos vendidos están sujetos a las condiciones generales de venta. Cualquier reclamación debe realizarse dentro de los 7 días posteriores a la recepción. Las devoluciones solo se aceptan para productos defectuosos con el recibo original.',
                      style: const pw.TextStyle(fontSize: 6.5),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),

              // 6. SIGNATURE LINES AT THE BOTTOM
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Cliente', style: const pw.TextStyle(fontSize: 8)),
                        pw.SizedBox(height: 4),
                        pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Entrega', style: const pw.TextStyle(fontSize: 8)),
                        pw.SizedBox(height: 4),
                        pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Pagado', style: const pw.TextStyle(fontSize: 8)),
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
