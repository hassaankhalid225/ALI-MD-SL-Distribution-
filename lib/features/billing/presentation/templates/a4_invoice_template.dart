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
        margin: const pw.EdgeInsets.only(left: 28, right: 28, top: 6, bottom: 20),
        build: (pw.Context context) {
          final customer = invoice.client;
          final customerAddressLines = <String>[];

          if (customer != null) {
            final street = [customer.streetName, customer.streetNumber].where((v) => v.trim().isNotEmpty).join(' ').trim();
            if (street.isNotEmpty) customerAddressLines.add(street);
            final postalCity = [customer.postalCode, customer.city].where((v) => v.trim().isNotEmpty).join(' ').trim();
            if (postalCity.isNotEmpty) customerAddressLines.add(postalCity);
            if (customer.province.trim().isNotEmpty) customerAddressLines.add(customer.province.trim());
          }

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null)
                pw.Align(
                  alignment: pw.Alignment.topCenter,
                  child: pw.Image(logo, height: 82, width: 82),
                ),
              pw.SizedBox(height: 2),
              pw.Container(
                width: double.infinity,
                child: pw.Text(
                  settings.shopName,
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.left,
                ),
              ),
              pw.SizedBox(height: 18),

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
                        padding: const pw.EdgeInsets.all(7),
                        decoration: pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Albarán:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            pw.Text('Núm.: ${invoice.invoiceNumber}', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('Fecha: ${DateFormatter.formatDateTime(invoice.issueDate)}', style: const pw.TextStyle(fontSize: 8)),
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
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(7),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Cliente:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            pw.Text(customer?.name ?? 'Cliente General', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            if (customer?.phoneNumber != null && customer!.phoneNumber.isNotEmpty)
                              pw.Text(customer!.phoneNumber, style: const pw.TextStyle(fontSize: 8)),
                            ...customerAddressLines.map((line) => pw.Text(line, style: const pw.TextStyle(fontSize: 8))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 200),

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
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                          child: pw.Text(settings.shopName, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                        ),
                        pw.SizedBox(),
                        pw.SizedBox(),
                        pw.SizedBox(),
                        pw.SizedBox(),
                      ],
                    ),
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

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    'Total a pagar: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),

              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Pendiente de pago: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Este importe representa el saldo total pendiente.',
                      style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text('Empleado: _________________________', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 8),

              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Text(
                  'Productos vendidos según condiciones generales de venta. Reclamos dentro de 7 días desde la entrega. Devoluciones solo por defectos con recibo original.',
                  style: const pw.TextStyle(fontSize: 7),
                  maxLines: 2,
                ),
              ),
              pw.SizedBox(height: 10),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Cliente', style: pw.TextStyle(fontSize: 9)),
                        pw.SizedBox(height: 4),
                        pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Repartidor', style: pw.TextStyle(fontSize: 9)),
                        pw.SizedBox(height: 4),
                        pw.Container(width: 120, height: 0.5, color: PdfColors.black),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text('Pagado', style: pw.TextStyle(fontSize: 9)),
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
