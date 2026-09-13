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
    bool forcePreview = false,
  }) async {
    final resolvedTemplate = preferredTemplate ?? settings.defaultTemplate;
    // If every-time edit is disabled and forcePreview is not explicitly set,
    // print directly using the saved settings (font size and disclaimer preference)
    if (!forcePreview && !settings.enableInvoiceEditEveryTime) {
      await printDirect(
        invoice: invoice,
        settings: settings,
        preferredTemplate: resolvedTemplate,
        fontSize: settings.invoiceFontSize,
        showDisclaimer: settings.showInvoiceDisclaimer,
      );
      return;
    }

    await InvoicePrintPreviewDialog.show(
      context,
      invoice: invoice,
      settings: settings,
      preferredTemplate: resolvedTemplate,
    );
  }

  static Future<void> printDirect({
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
    double? fontSize,
    bool? showDisclaimer,
  }) async {
    final template = preferredTemplate ?? settings.defaultTemplate;
    final isThermal = template == 'thermal';
    final effectiveFontSize = fontSize ?? settings.invoiceFontSize;
    final effectiveDisclaimer = showDisclaimer ?? settings.showInvoiceDisclaimer;

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async {
        if (isThermal) {
          final pdfDoc = await ThermalReceiptTemplate.build(
            invoice,
            settings,
            effectiveFontSize,
            effectiveDisclaimer,
          );
          return pdfDoc.save();
        } else {
          final pdfDoc = await A4InvoiceTemplate.build(
            invoice,
            settings,
            format,
            effectiveFontSize,
            effectiveDisclaimer,
          );
          return pdfDoc.save();
        }
      },
      name: 'Invoice_${invoice.invoiceNumber}${invoice.ticketNumber != null ? "_${invoice.ticketNumber}" : ""}',
    );
  }
}
