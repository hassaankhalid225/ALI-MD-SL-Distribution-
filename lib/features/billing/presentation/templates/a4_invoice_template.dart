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
        margin: const pw.EdgeInsets.only(left: 30, right: 30, top: 10, bottom: 30),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // === LOGO: flush against top margin, centered ===
              if (logo != null)
                pw.Center(
                  child: pw.Image(logo, height: 80, width: 80),
                ),
              pw.SizedBox(height: 6),

              // === INVOICE + CUSTOMER bordered section ===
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
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          border: pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Albaran:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            pw.Text('Num.: ${invoice.invoiceNumber}', style: const pw.TextStyle(fontSize: 8)),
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
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Cliente:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 3),
                            pw.Text(
                              invoice.client?.name ?? 'Cliente General',
                              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                            ),
                            if (invoice.client?.phoneNumber != null && invoice.client!.phoneNumber.isNotEmpty)
                              pw.Text(invoice.client!.phoneNumber, style: const pw.TextStyle(fontSize: 8)),
                            if (invoice.client != null && invoice.client!.fullAddress.isNotEmpty)
                              pw.Text(invoice.client!.fullAddress, style: const pw.TextStyle(fontSize: 8)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),

              // === STORE NAME ATTACHED TO TABLE HEADER ===
              pw.Container(
                width: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    // Store name row
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: const pw.BoxDecoration(
                        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 0.5)),
                      ),
                      child: pw.Text(
                        settings.shopName,
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    // Product table
                    pw.Table(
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
                  ],
                ),
              ),
              pw.SizedBox(height: 4),

              // Total to pay
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text(
                    'Total a pagar: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),

              // === PENDING AMOUNT BOX ===
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Pendiente de Pago: ${CurrencyFormatter.format(invoice.totalAmount, symbol: settings.currencySymbol)}',
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Este importe representa el saldo total pendiente',
                      style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),

              // Employee
              pw.Text('Empleado: _________________________', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 8),

              // === DISCLAIMER (Spanish only, 2 lines max) ===
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Los productos vendidos estan sujetos a las condiciones generales de venta. '
                      'Cualquier reclamacion debe realizarse dentro de los 7 dias posteriores a la recepcion. '
                      'Las devoluciones solo se aceptan para productos defectuosos con el recibo original.',
                      style: const pw.TextStyle(fontSize: 7),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),

              // === SIGNATURES ===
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
