import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/billing/presentation/templates/a4_invoice_template.dart';
import '../../features/billing/presentation/templates/thermal_receipt_template.dart';
import '../../features/billing/presentation/widgets/invoice_print_preview_dialog.dart';
import '../../features/settings/data/models/app_settings_model.dart';

class PrinterHelper {
  PrinterHelper._();

  static Future<void> showPrintPreview(
    BuildContext context, {
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
  }) async {
    await InvoicePrintPreviewDialog.show(
      context,
      invoice: invoice,
      settings: settings,
      preferredTemplate: preferredTemplate,
    );
  }

  static Future<void> printDirect({
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
    double? fontSize,
    bool? showDisclaimer,
  }) async {
    final template = preferredTemplate ?? invoice.templateStyle;
    final isThermal = template == 'thermal';

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async {
        if (isThermal) {
          final pdfDoc = await ThermalReceiptTemplate.build(
            invoice,
            settings,
            fontSize,
            showDisclaimer,
          );
          return pdfDoc.save();
        } else {
          final pdfDoc = await A4InvoiceTemplate.build(
            invoice,
            settings,
            format,
            fontSize,
            showDisclaimer,
          );
          return pdfDoc.save();
        }
      },
      name: 'Invoice_${invoice.ticketNumber ?? invoice.invoiceNumber}',
    );
  }
}
