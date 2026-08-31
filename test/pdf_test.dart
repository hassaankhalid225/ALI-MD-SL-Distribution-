import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('A4 invoice template builds without overflow in the footer area', () async {
    final amiriBytes = File('assets/fonts/Amiri-Regular.ttf').readAsBytesSync();
    final fontAmiri = pw.Font.ttf(ByteData.sublistView(amiriBytes));

    final invoice = {
      'invoiceNumber': 'INV-20260901-0002',
      'issueDate': DateTime(2026, 9, 1, 15, 24),
      'ticketNumber': 'INV-20260901-0002',
      'status': 'pending',
      'totalAmount': 101.85,
      'client': null,
      'items': [
        for (var i = 0; i < 12; i++)
          {
            'productName': 'Product ${i + 1} With Long Name To Stress The Invoice Layout',
            'quantity': 1,
            'unitPrice': 12.5,
            'discount': 0,
            'totalPrice': 12.5,
          }
      ],
    };

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.only(left: 24, right: 24, top: 14, bottom: 28),
        build: (pw.Context context) {
          return pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Header'),
              pw.SizedBox(height: 6),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    pw.Text('Pendiente de Pago: €101.85', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 1),
                    pw.Text('Este importe representa el saldo total pendiente', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Employee: ________________________', style: const pw.TextStyle(fontSize: 8.5)),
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
                    pw.Text('All expenses and taxes are included in the total.', style: const pw.TextStyle(fontSize: 7)),
                    pw.SizedBox(height: 1.5),
                    pw.Text('-Inspeccione todos los productos cuidadosamente antes de firmar. Si algo esta roto o falta, anotelo en el recibo. De lo contrario, no nos hacemos responsables.', style: const pw.TextStyle(fontSize: 7)),
                    pw.SizedBox(height: 1.5),
                    pw.Text('-Please inspect all products carefully before signing. If anything is broken or missing, note it on the receipt. Otherwise, we cannot be held responsible', style: const pw.TextStyle(fontSize: 7)),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'براہ کرم دستخط کرنے سے پہلے تمام مصنوعات کا بغور معائنہ کریں۔ اگر کوئی چیز ٹوٹی یا غائب ہو تو اسے رسید پر نوٹ کریں۔ بصورت دیگر ہم ذمہ دار نہیں ہوں گے۔',
                      style: pw.TextStyle(font: fontAmiri, fontSize: 7.5),
                      textDirection: pw.TextDirection.rtl,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    expect(() => pdf.save(), returnsNormally);
  });

  test('Test centered logo without duplicate text', () async {
    final amiriBytes = File('assets/fonts/Amiri-Regular.ttf').readAsBytesSync();
    final fontAmiri = pw.Font.ttf(ByteData.sublistView(amiriBytes));

    final logoBytes = File('assets/logo/image.png').readAsBytesSync();
    final logo = pw.MemoryImage(logoBytes);

    final theme = pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
      fontFallback: [fontAmiri],
    );

    final pdf = pw.Document(theme: theme);
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.only(left: 24, right: 24, top: 14, bottom: 28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // 1. Centered Logo without text
              pw.Center(
                child: pw.Image(logo, height: 52),
              ),
              pw.SizedBox(height: 5),
              pw.Container(width: double.infinity, height: 0.8, color: PdfColors.black),
              pw.SizedBox(height: 6),

              // 2. Invoice Meta Box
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
                            pw.Text('Invoice:', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 1),
                            pw.Text('Num.: INV-20260901-0002', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('Date: 01-09-2026 03:24', style: const pw.TextStyle(fontSize: 8)),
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
                            pw.Text('Customer:', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 1),
                            pw.Text('döner_kebab', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                            pw.Text('657390839', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('Antojitos de mi jesus 64', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('12600 La Vall d\'Uixó', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('Castelló', style: const pw.TextStyle(fontSize: 8)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              // Table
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
                        _cell('Product:'),
                        _cell('Quantity:', align: pw.Alignment.center),
                        _cell('Price:', align: pw.Alignment.centerRight),
                        _cell('Disc.:', align: pw.Alignment.center),
                        _cell('Total:', align: pw.Alignment.centerRight),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _cell('Mayonesa Amd 10L'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€14.00', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€14.00', align: pw.Alignment.centerRight),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _cell('Ketchup Mad 5L'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€14.00', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€14.00', align: pw.Alignment.centerRight),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _cell('10L picante'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€31.00', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€31.00', align: pw.Alignment.centerRight),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _cell('Aceite amd freir 25L'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€38.00', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€38.00', align: pw.Alignment.centerRight),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),

              // Total
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text('Total to pay:  ', style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
                  pw.Text('€101.85', style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 4),

              // Pendiente
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    pw.Text('Pendiente de Pago: €101.85', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 1),
                    pw.Text('Este importe representa el saldo total pendiente', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                  ],
                ),
              ),

              pw.Spacer(),

              pw.Text('Employee: ________________________', style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 5),

              // Disclaimer
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('All expenses and taxes are included in the total.', style: const pw.TextStyle(fontSize: 7)),
                    pw.SizedBox(height: 1.5),
                    pw.Text('-Inspeccione todos los productos cuidadosamente antes de firmar. Si algo esta roto o falta, anotelo en el recibo. De lo contrario, no nos hacemos responsables.', style: const pw.TextStyle(fontSize: 7)),
                    pw.SizedBox(height: 1.5),
                    pw.Text('-Please inspect all products carefully before signing. If anything is broken or missing, note it on the receipt. Otherwise, we cannot be held responsible', style: const pw.TextStyle(fontSize: 7)),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'براہ کرم دستخط کرنے سے پہلے تمام مصنوعات کا بغور معائنہ کریں۔ اگر کوئی چیز ٹوٹی یا غائب ہو تو اسے رسید پر نوٹ کریں۔ بصورت دیگر ہم ذمہ دار نہیں ہوں گے۔',
                      style: pw.TextStyle(font: fontAmiri, fontSize: 7.5),
                      textDirection: pw.TextDirection.rtl,
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),

              // Signatures
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      pw.Text('Customer ', style: const pw.TextStyle(fontSize: 8.5)),
                      pw.Container(width: 110, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Delivery ', style: const pw.TextStyle(fontSize: 8.5)),
                      pw.Container(width: 110, height: 0.5, color: PdfColors.black),
                    ],
                  ),
                  pw.Row(
                    children: [
                      pw.Text('Paid ', style: const pw.TextStyle(fontSize: 8.5)),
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

    final file = File('test_output.pdf');
    await file.writeAsBytes(await pdf.save());
    print('Generated test_output.pdf with centered logo');
  });
}

pw.Widget _cell(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
    child: pw.Align(
      alignment: align,
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 8.5)),
    ),
  );
}
