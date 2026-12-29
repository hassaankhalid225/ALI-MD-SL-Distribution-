import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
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

  /// How long to wait for the printer to accept a job before reporting an error.
  @visibleForTesting
  static Duration printTimeout = const Duration(seconds: 40);

  static String? _savedPrinterName;
  static bool _savedPrinterLoaded = false;

  static Future<File?> _printerFile() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationSupportDirectory();
      return File('${dir.path}${Platform.pathSeparator}printer.txt');
    } catch (_) {
      return null;
    }
  }

  /// Printer the cashier chose in the print popup, saved on this computer.
  static Future<String?> savedPrinterName() async {
    if (!_savedPrinterLoaded) {
      _savedPrinterLoaded = true;
      try {
        final file = await _printerFile();
        if (file != null && await file.exists()) {
          final name = (await file.readAsString()).trim();
          _savedPrinterName = name.isEmpty ? null : name;
        }
      } catch (_) {}
    }
    return _savedPrinterName;
  }

  static Future<void> savePrinterName(String name) async {
    _savedPrinterName = name;
    _savedPrinterLoaded = true;
    try {
      final file = await _printerFile();
      if (file != null) {
        await file.parent.create(recursive: true);
        await file.writeAsString(name);
      }
    } catch (_) {}
  }

  /// Printers this computer can print to directly (empty on the web).
  static Future<List<Printer>> listPrinters() async {
    try {
      final info = await Printing.info();
      if (!info.directPrint || !info.canListPrinters) return [];
      return await Printing.listPrinters();
    } catch (_) {
      return [];
    }
  }

  /// The saved printer if it is still installed, otherwise the Windows default
  /// printer, otherwise the only printer. Null when none of these apply.
  static Printer? choosePrinter(List<Printer> printers, String? savedName) {
    if (savedName != null) {
      for (final printer in printers) {
        if (printer.name == savedName) return printer;
      }
    }
    for (final printer in printers) {
      if (printer.isDefault) return printer;
    }
    return printers.length == 1 ? printers.first : null;
  }

  /// Prints straight to [printer] (or the saved/default printer), without the
  /// Windows print dialog. Each copy is sent as its own print job. Falls back to
  /// the system dialog only when no printer can be chosen (e.g. on the web):
  /// there [onLayoutAllCopies], a document holding every copy, is printed as
  /// one job so the copies are not lost.
  /// Returns the printer used, or null when the system dialog was shown.
  static Future<Printer?> printPdf({
    required LayoutCallback onLayout,
    required String name,
    int copies = 1,
    Printer? printer,
    LayoutCallback? onLayoutAllCopies,
  }) async {
    final count = copies < 1 ? 1 : copies;
    final target = printer ?? choosePrinter(await listPrinters(), await savedPrinterName());

    if (target == null) {
      await Printing.layoutPdf(
        onLayout: count > 1 && onLayoutAllCopies != null ? onLayoutAllCopies : onLayout,
        name: name,
      );
      return null;
    }

    for (var i = 0; i < count; i++) {
      final sent = await Future.value(
        Printing.directPrintPdf(
          printer: target,
          onLayout: onLayout,
          name: name,
          // Same paper size/settings as the printer's own defaults (like the old dialog)
          usePrinterSettings: true,
        ),
      ).timeout(
        printTimeout,
        onTimeout: () => throw Exception(
          'La impresora "${target.name}" no respondió. '
          'Compruebe que esté encendida y conectada, o elija otra impresora.',
        ),
      );
      if (!sent) {
        throw Exception('La impresora "${target.name}" no aceptó la impresión.');
      }
    }
    return target;
  }

  /// Opens the Windows print dialog (manual choice of printer, paper and copies).
  static Future<void> printWithSystemDialog({
    required LayoutCallback onLayout,
    required String name,
  }) async {
    await Printing.layoutPdf(onLayout: onLayout, name: name);
  }

  /// Shows the invoice before printing (or prints it straight away when the
  /// preview is turned off). With [allowEdit] the preview has an "Editar pedido"
  /// button: returns true when it was pressed, so the caller opens the order
  /// in the POS.
  static Future<bool> showPrintPreview(
    BuildContext context, {
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
    bool forcePreview = false,
    bool? showLogo,
    bool allowEdit = false,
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
        return false;
      }

      return await InvoicePrintPreviewDialog.show(
        context,
        invoice: invoice,
        settings: settings,
        preferredTemplate: resolvedTemplate,
        allowEdit: allowEdit,
      );
    } catch (e) {
      if (context.mounted) {
        AppFeedback.showError(context, 'Error al generar vista previa o imprimir: $e');
      }
      return false;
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

      Future<Uint8List> build(PdfPageFormat format, int copies) async {
        if (isThermal) {
          final pdfDoc = await ThermalReceiptTemplate.build(
            invoice,
            settings,
            effectiveFontSize,
            effectiveDisclaimer,
            effectiveShowLogo,
            copies,
          );
          return pdfDoc.save();
        }
        final pdfDoc = await A4InvoiceTemplate.build(
          invoice,
          settings,
          format,
          effectiveFontSize,
          effectiveDisclaimer,
          settings.invoiceProductFontSize,
          effectiveShowLogo,
          copies,
        );
        return pdfDoc.save();
      }

      await printPdf(
        onLayout: (format) => build(format, 1),
        onLayoutAllCopies: (format) => build(format, lastCopies),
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
