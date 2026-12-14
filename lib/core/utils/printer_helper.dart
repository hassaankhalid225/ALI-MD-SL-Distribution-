import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../../features/billing/data/models/invoice_model.dart';
import '../../features/billing/presentation/templates/a4_invoice_template.dart';
import '../../features/billing/presentation/templates/thermal_receipt_template.dart';
import '../../features/billing/presentation/widgets/invoice_print_preview_dialog.dart';
import '../../features/settings/data/models/app_settings_model.dart';

import '../widgets/app_feedback.dart';

class PrinterHelper {
  PrinterHelper._();

  /// Number of copies chosen most recently in the print popup. Also used when
  /// invoices are printed directly without the popup.
  static int lastCopies = 1;

  /// Prints straight to the default Windows printer, without the system print
  /// dialog. Each copy is sent as its own print job. Falls back to the system
  /// dialog only when no default printer can be used (e.g. in the web version).
  static Future<void> printPdf({
    required LayoutCallback onLayout,
    required String name,
    int copies = 1,
  }) async {
    final count = copies < 1 ? 1 : copies;
    final printer = await _findDefaultPrinter();

    for (var i = 0; i < count; i++) {
      if (printer == null) {
        await Printing.layoutPdf(onLayout: onLayout, name: name);
        continue;
      }
      final sent = await Printing.directPrintPdf(
        printer: printer,
        onLayout: onLayout,
        name: name,
        // Same paper size/settings as the printer's own defaults (like the old dialog)
        usePrinterSettings: true,
      );
      if (!sent) {
        throw Exception('La impresora "${printer.name}" no aceptó la impresión.');
      }
    }
  }

  static Future<Printer?> _findDefaultPrinter() async {
    try {
      final info = await Printing.info();
      if (!info.directPrint || !info.canListPrinters) return null;
      final printers = await Printing.listPrinters();
      for (final printer in printers) {
        if (printer.isDefault) return printer;
      }
      return printers.length == 1 ? printers.first : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> showPrintPreview(
    BuildContext context, {
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
    bool forcePreview = false,
    bool? showLogo,
  }) async {
    try {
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
          showLogo: showLogo ?? settings.showInvoiceLogo,
          context: context,
        );
        return;
      }

      await InvoicePrintPreviewDialog.show(
        context,
        invoice: invoice,
        settings: settings,
        preferredTemplate: resolvedTemplate,
      );
    } catch (e) {
      if (context.mounted) {
        AppFeedback.showError(context, 'Error al generar vista previa o imprimir: $e');
      }
    }
  }

  static Future<void> printDirect({
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
    double? fontSize,
    bool? showDisclaimer,
    bool? showLogo,
    BuildContext? context,
  }) async {
    try {
      final template = preferredTemplate ?? settings.defaultTemplate;
      final isThermal = template == 'thermal';
      final effectiveFontSize = fontSize ?? settings.invoiceFontSize;
      final effectiveDisclaimer = showDisclaimer ?? settings.showInvoiceDisclaimer;
      final effectiveShowLogo = showLogo ?? settings.showInvoiceLogo;

      await printPdf(
        onLayout: (PdfPageFormat format) async {
          if (isThermal) {
            final pdfDoc = await ThermalReceiptTemplate.build(
              invoice,
              settings,
              effectiveFontSize,
              effectiveDisclaimer,
              effectiveShowLogo,
            );
            return pdfDoc.save();
          } else {
            final pdfDoc = await A4InvoiceTemplate.build(
              invoice,
              settings,
              format,
              effectiveFontSize,
              effectiveDisclaimer,
              settings.invoiceProductFontSize,
              effectiveShowLogo,
            );
            return pdfDoc.save();
          }
        },
        name: 'Invoice_${invoice.invoiceNumber}${invoice.ticketNumber != null ? "_${invoice.ticketNumber}" : ""}',
        copies: lastCopies,
      );
    } catch (e) {
      if (context != null && context.mounted) {
        AppFeedback.showError(context, 'Error al imprimir ticket: $e');
      }
    }
  }

  static Future<void> shareInvoice({
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
    double? fontSize,
    bool? showDisclaimer,
    double? productFontSize,
    bool? showLogo,
    BuildContext? context,
  }) async {
    try {
      final template = preferredTemplate ?? settings.defaultTemplate;
      final isThermal = template == 'thermal';
      final effectiveFontSize = fontSize ?? settings.invoiceFontSize;
      final effectiveDisclaimer = showDisclaimer ?? settings.showInvoiceDisclaimer;
      final effectiveProductFontSize = productFontSize ?? settings.invoiceProductFontSize;
      final effectiveShowLogo = showLogo ?? settings.showInvoiceLogo;

      final pdfDoc = isThermal
          ? await ThermalReceiptTemplate.build(
              invoice,
              settings,
              effectiveFontSize,
              effectiveDisclaimer,
              effectiveShowLogo,
            )
          : await A4InvoiceTemplate.build(
              invoice,
              settings,
              PdfPageFormat.a4,
              effectiveFontSize,
              effectiveDisclaimer,
              effectiveProductFontSize,
              effectiveShowLogo,
            );

      final pdfBytes = await pdfDoc.save();
      final fileName = 'Invoice_${invoice.ticketNumber ?? invoice.invoiceNumber}.pdf';

      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: fileName,
        subject: 'Factura ${invoice.invoiceNumber}',
        body: 'Factura ${invoice.invoiceNumber} - ${settings.shopName}',
      );
    } catch (e) {
      if (context != null && context.mounted) {
        AppFeedback.showError(context, 'Error al compartir factura: $e');
      }
    }
  }
}
