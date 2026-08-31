import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Test compact A4 and Letter invoice to prevent web print bottom cutoff', () async {
    final amiriBytes = File('assets/fonts/Amiri-Regular.ttf').readAsBytesSync();
    final fontAmiri = pw.Font.ttf(ByteData.sublistView(amiriBytes));

    final theme = pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
      fontFallback: [fontAmiri],
    );

    // Build PDF for Letter format (shorter height = 279.4mm / 792pt) to test worst-case cutoff
    final pdfLetter = pw.Document(theme: theme);
    pdfLetter.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter, // 792pt height vs 842pt A4 height
        margin: const pw.EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text('ALI MD SL', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    pw.Text('DISTRIBUCIÓN', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Container(width: double.infinity, height: 0.8, color: PdfColors.black),
              pw.SizedBox(height: 6),

              // Invoice & Customer Meta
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
                            pw.Text('Num.: INV-20260901-0001', style: const pw.TextStyle(fontSize: 8)),
                            pw.Text('Date: 01-09-2026 00:33', style: const pw.TextStyle(fontSize: 8)),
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
                        _cell('Servilleta 30x30 AMO'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€22.00', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€22.00', align: pw.Alignment.centerRight),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _cell('100ud Tenedores'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€26.00', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€26.00', align: pw.Alignment.centerRight),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _cell('10L picante'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€555.00', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€555.00', align: pw.Alignment.centerRight),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _cell('Duram tortillas 30cc'),
                        _cell('1', align: pw.Alignment.center),
                        _cell('€16.50', align: pw.Alignment.centerRight),
                        _cell('-', align: pw.Alignment.center),
                        _cell('€16.50', align: pw.Alignment.centerRight),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),

              // Total to pay row
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text('Total to pay:  ', style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
                  pw.Text('€650.48', style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 4),

              // Pendiente Box
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    pw.Text('Pendiente de Pago: €650.48', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 1),
                    pw.Text('Este importe representa el saldo total pendiente', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                  ],
                ),
              ),

              // Footer pushed to bottom
              pw.Spacer(),

              pw.Text('Employee: ________________________', style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 5),

              // Multi-language terms box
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

              // Signatures row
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
    await file.writeAsBytes(await pdfLetter.save());
    print('Saved Letter format test to test_output.pdf');
  });
}

pw.Widget _cell(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
    child: pw.Align(
      alignment: align,
      child: pw.Text(
        text,
        style: const pw.TextStyle(fontSize: 8.5),
      ),
    ),
  );
}
