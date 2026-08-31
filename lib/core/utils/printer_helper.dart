import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/billing/presentation/templates/a4_invoice_template.dart';
import '../../features/billing/presentation/templates/thermal_receipt_template.dart';
import '../../features/settings/data/models/app_settings_model.dart';

class PrinterHelper {
  PrinterHelper._();

  static Future<void> showPrintPreview(
    BuildContext context, {
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
  }) async {
    final template = preferredTemplate ?? invoice.templateStyle;
    final isThermal = template == 'thermal';

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async {
        if (isThermal) {
          final pdfDoc = await ThermalReceiptTemplate.build(invoice, settings);
          return pdfDoc.save();
        } else {
          final pdfDoc = await A4InvoiceTemplate.build(invoice, settings, format);
          return pdfDoc.save();
        }
      },
      name: 'Invoice_${invoice.invoiceNumber}',
    );
  }
}
