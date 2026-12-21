import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/data/models/app_settings_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/invoice_model.dart';
import '../templates/a4_invoice_template.dart';
import '../templates/thermal_receipt_template.dart';

class InvoicePrintPreviewDialog extends ConsumerStatefulWidget {
  final DBInvoice invoice;
  final AppSettings settings;
  final String? preferredTemplate;

  const InvoicePrintPreviewDialog({
    super.key,
    required this.invoice,
    required this.settings,
    this.preferredTemplate,
  });

  static Future<void> show(
    BuildContext context, {
    required DBInvoice invoice,
    required AppSettings settings,
    String? preferredTemplate,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: InvoicePrintPreviewDialog(
          invoice: invoice,
          settings: settings,
          preferredTemplate: preferredTemplate,
        ),
      ),
    );
  }

  @override
  ConsumerState<InvoicePrintPreviewDialog> createState() => _InvoicePrintPreviewDialogState();
}

class _InvoicePrintPreviewDialogState extends ConsumerState<InvoicePrintPreviewDialog> {
  late double _fontSize;
  late double _productFontSize;
  late bool _showDisclaimer;
  late bool _showLogo;
  late String _template;
  late bool _enableInvoiceEditEveryTime;
  late int _copies;
  bool _printing = false;
  List<Printer> _printers = const [];
  Printer? _printer;

  @override
  void initState() {
    super.initState();
    _copies = PrinterHelper.lastCopies;
    _fontSize = widget.settings.invoiceFontSize;
    _productFontSize = widget.settings.invoiceProductFontSize;
    _showDisclaimer = widget.settings.showInvoiceDisclaimer;
    _showLogo = widget.settings.showInvoiceLogo;
    _enableInvoiceEditEveryTime = widget.settings.enableInvoiceEditEveryTime;
    _template = widget.preferredTemplate ?? widget.invoice.templateStyle;
    if (_template.isEmpty) _template = 'classic';
    _loadPrinters();
  }

  Future<void> _loadPrinters() async {
    final printers = await PrinterHelper.listPrinters();
    final saved = await PrinterHelper.savedPrinterName();
    if (!mounted) return;
    setState(() {
      _printers = printers;
      _printer = PrinterHelper.choosePrinter(printers, saved);
    });
  }

  Future<Uint8List> _buildPdf(PdfPageFormat format, [int copies = 1]) async {
    if (_template == 'thermal') {
      final pdfDoc = await ThermalReceiptTemplate.build(
        widget.invoice,
        widget.settings,
        _fontSize,
        _showDisclaimer,
        _showLogo,
        copies,
      );
      return pdfDoc.save();
    }
    final pdfDoc = await A4InvoiceTemplate.build(
      widget.invoice,
      widget.settings,
      format,
      _fontSize,
      _showDisclaimer,
      _productFontSize,
      _showLogo,
      copies,
    );
    return pdfDoc.save();
  }

  String get _jobName => 'Invoice_${widget.invoice.ticketNumber ?? widget.invoice.invoiceNumber}';

  /// Prints the selected number of copies straight to the chosen printer
  /// (no Windows print dialog), then closes the popup.
  Future<void> _handlePrint() async {
    if (_printing) return;
    setState(() => _printing = true);
    PrinterHelper.lastCopies = _copies;
    try {
      final usedPrinter = await PrinterHelper.printPdf(
        onLayout: _buildPdf,
        onLayoutAllCopies: (format) => _buildPdf(format, _copies),
        name: _jobName,
        copies: _copies,
        printer: _printer,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.pop(context);
      final what = _copies == 1 ? 'Factura enviada' : '$_copies copias enviadas';
      messenger?.showSnackBar(
        SnackBar(
          content: Text(usedPrinter == null ? '$what a imprimir' : '$what a ${usedPrinter.name}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _printing = false);
        AppFeedback.showError(context, 'Error al imprimir: $e');
      }
    }
  }

  /// Backup option: the Windows print dialog, where printer, paper and copies
  /// are chosen by hand.
  Future<void> _handleSystemDialogPrint() async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      await PrinterHelper.printWithSystemDialog(onLayout: _buildPdf, name: _jobName);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _printing = false);
        AppFeedback.showError(context, 'Error al imprimir: $e');
      }
    }
  }

  Widget _buildPrinterSelector(Color textPrimary, Color border) {
    if (_printers.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(Icons.print_outlined, size: 16, color: textPrimary),
          const SizedBox(width: 6),
          Text(
            'Printer',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textPrimary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  isDense: true,
                  value: _printer?.name,
                  hint: const Text('Choose printer', style: TextStyle(fontSize: 12)),
                  items: [
                    for (final printer in _printers)
                      DropdownMenuItem(
                        value: printer.name,
                        child: Text(
                          printer.isDefault ? '${printer.name} (predeterminada)' : printer.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                  onChanged: _printing
                      ? null
                      : (name) {
                          if (name == null) return;
                          setState(() => _printer = _printers.firstWhere((p) => p.name == name));
                          PrinterHelper.savePrinterName(name);
                        },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopiesSelector(Color textPrimary) {
    return Row(
      children: [
        Icon(Icons.copy_all_outlined, size: 16, color: textPrimary),
        const SizedBox(width: 6),
        Text(
          'Copies',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textPrimary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppColors.brandYellow,
              selectedForegroundColor: Colors.black,
            ),
            segments: const [
              ButtonSegment(value: 1, label: Text('1', style: TextStyle(fontSize: 12))),
              ButtonSegment(value: 2, label: Text('2', style: TextStyle(fontSize: 12))),
              ButtonSegment(value: 3, label: Text('3', style: TextStyle(fontSize: 12))),
            ],
            selected: {_copies},
            onSelectionChanged: (set) => setState(() => _copies = set.first),
          ),
        ),
      ],
    );
  }

  String get _printLabel => _copies == 1 ? 'Print Invoice' : 'Print $_copies Copies';

  Future<void> _handleShare() async {
    try {
      final isThermal = _template == 'thermal';
      final Uint8List pdfBytes;
      if (isThermal) {
        final pdfDoc = await ThermalReceiptTemplate.build(
          widget.invoice,
          widget.settings,
          _fontSize,
          _showDisclaimer,
          _showLogo,
        );
        pdfBytes = await pdfDoc.save();
      } else {
        final pdfDoc = await A4InvoiceTemplate.build(
          widget.invoice,
          widget.settings,
          PdfPageFormat.a4,
          _fontSize,
          _showDisclaimer,
          _productFontSize,
          _showLogo,
        );
        pdfBytes = await pdfDoc.save();
      }

      final fileName = 'Invoice_${widget.invoice.ticketNumber ?? widget.invoice.invoiceNumber}.pdf';
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: fileName,
        subject: 'Factura ${widget.invoice.invoiceNumber}',
        body: 'Factura ${widget.invoice.invoiceNumber} - ${widget.settings.shopName}',
      );
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error al compartir factura: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    return Container(
      width: isMobile ? double.infinity : 1050,
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.print_outlined, color: primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        'Invoice Print & Preview',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.deepPurpleAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Invoice: ${widget.invoice.invoiceNumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurpleAccent,
                          ),
                        ),
                      ),
                      if (widget.invoice.ticketNumber != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Ticket: ${widget.invoice.ticketNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.teal.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          CurrencyFormatter.format(
                            widget.invoice.totalAmount,
                            symbol: widget.settings.currencySymbol,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: textMuted, size: 20),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),

          // Main Body: Side Controls + PDF Preview Canvas
          Expanded(
            child: isMobile
                ? _buildMobileLayout(border, textPrimary, textMuted, isDark)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Side Controls Panel
                      SizedBox(
                        width: 290,
                        child: _buildControlsPanel(border, textPrimary, textMuted, isDark),
                      ),
                      VerticalDivider(width: 1, thickness: 1, color: border),

                      // Live Interactive PDF Preview
                      Expanded(
                        child: _buildPreviewCanvas(),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsPanel(Color border, Color textPrimary, Color textMuted, bool isDark) {
    return Container(
      color: isDark ? AppColors.darkBackground : const Color(0xFFF8FAFC),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 0. Show Logo Toggle (Yes / No)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _showLogo
                            ? Colors.teal.withValues(alpha: 0.4)
                            : border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.image_outlined,
                                  size: 16,
                                  color: _showLogo ? Colors.teal : textMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Show Logo',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _showLogo
                                    ? Colors.teal.withValues(alpha: 0.15)
                                    : Colors.grey.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _showLogo ? 'Yes (ON)' : 'No (OFF)',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _showLogo ? Colors.teal : textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Include or hide company logo on this invoice.',
                          style: TextStyle(fontSize: 10.5, color: textMuted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(value: true, label: Text('Yes', style: TextStyle(fontSize: 11))),
                                  ButtonSegment(value: false, label: Text('No', style: TextStyle(fontSize: 11))),
                                ],
                                selected: {_showLogo},
                                onSelectionChanged: (set) {
                                  setState(() => _showLogo = set.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 1. Show Disclaimer Toggle (Yes / No)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _showDisclaimer
                            ? Colors.blue.withValues(alpha: 0.4)
                            : border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  size: 16,
                                  color: _showDisclaimer ? Colors.blue : textMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Show Disclaimer',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _showDisclaimer
                                    ? Colors.blue.withValues(alpha: 0.15)
                                    : Colors.grey.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _showDisclaimer ? 'Yes (ON)' : 'No (OFF)',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _showDisclaimer ? Colors.blue : textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Toggle to include or omit the legal warranty and inspection box at the bottom.',
                          style: TextStyle(fontSize: 10.5, color: textMuted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(value: true, label: Text('Yes', style: TextStyle(fontSize: 11))),
                                  ButtonSegment(value: false, label: Text('No', style: TextStyle(fontSize: 11))),
                                ],
                                selected: {_showDisclaimer},
                                onSelectionChanged: (set) {
                                  setState(() => _showDisclaimer = set.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Font Size Controls
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.format_size, size: 16, color: Colors.deepPurpleAccent),
                                const SizedBox(width: 6),
                                Text(
                                  'Print Font Size',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.deepPurpleAccent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${_fontSize.toStringAsFixed(1)} pt',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepPurpleAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Adjust text size up or down to enlarge or reduce print text.',
                          style: TextStyle(fontSize: 10.5, color: textMuted),
                        ),
                        const SizedBox(height: 8),

                        // Quick +/- Buttons and Slider
                        Row(
                          children: [
                            IconButton(
                              onPressed: _fontSize > 7.0
                                  ? () => setState(() => _fontSize = (_fontSize - 0.5).clamp(7.0, 12.0))
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline, size: 20),
                              tooltip: 'Smaller (-0.5)',
                              visualDensity: VisualDensity.compact,
                            ),
                            Expanded(
                              child: Slider(
                                value: _fontSize,
                                min: 7.0,
                                max: 12.0,
                                divisions: 10,
                                label: '${_fontSize.toStringAsFixed(1)} pt',
                                onChanged: (val) => setState(() => _fontSize = val),
                              ),
                            ),
                            IconButton(
                              onPressed: _fontSize < 12.0
                                  ? () => setState(() => _fontSize = (_fontSize + 0.5).clamp(7.0, 12.0))
                                  : null,
                              icon: const Icon(Icons.add_circle_outline, size: 20),
                              tooltip: 'Larger (+0.5)',
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),

                        // Preset Chips
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _buildPresetChip('Small (7.5)', 7.5),
                            _buildPresetChip('Normal (8.5)', 8.5),
                            _buildPresetChip('Large (9.5)', 9.5),
                            _buildPresetChip('Extra (11.0)', 11.0),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Template Selection (Classic A4 vs Thermal)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Template Format',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'classic', label: Text('Classic A4', style: TextStyle(fontSize: 11))),
                            ButtonSegment(value: 'thermal', label: Text('Thermal', style: TextStyle(fontSize: 11))),
                          ],
                          selected: {_template},
                          onSelectionChanged: (set) => setState(() => _template = set.first),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Always Show Edit Dialog (Every Time Invoice Edit)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Always Show Edit Popup: ${_enableInvoiceEditEveryTime ? "Yes" : "No"}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _enableInvoiceEditEveryTime
                                    ? 'Show this edit popup on every invoice create.'
                                    : 'Directly print future invoices using saved font & disclaimer.',
                                style: TextStyle(fontSize: 10.5, color: textMuted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _enableInvoiceEditEveryTime,
                          onChanged: (val) {
                            setState(() => _enableInvoiceEditEveryTime = val);
                            final current = ref.read(settingsProvider);
                            ref.read(settingsProvider.notifier).updateSettings(
                                  current.copyWith(enableInvoiceEditEveryTime: val),
                                );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Printer to print on (saved on this computer)
          _buildPrinterSelector(textPrimary, border),

          // Number of copies to print
          _buildCopiesSelector(textPrimary),
          const SizedBox(height: 10),

          // Primary Actions: Share & Print
          Row(
            children: [
              Expanded(
                flex: 1,
                child: AppButton.outline(
                  label: 'Share',
                  icon: const Icon(Icons.share_outlined, size: 16),
                  onPressed: _handleShare,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: AppButton.primary(
                  label: _printLabel,
                  icon: const Icon(Icons.print, size: 18),
                  isLoading: _printing,
                  onPressed: _printing ? null : _handlePrint,
                ),
              ),
            ],
          ),
          if (_printers.isNotEmpty)
            Align(
              alignment: Alignment.center,
              child: TextButton.icon(
                onPressed: _printing ? null : _handleSystemDialogPrint,
                icon: Icon(Icons.open_in_new, size: 14, color: textMuted),
                label: Text(
                  'Print with Windows dialog',
                  style: TextStyle(fontSize: 11, color: textMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPresetChip(String label, double size) {
    final isSelected = (_fontSize - size).abs() < 0.25;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 10, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      selected: isSelected,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      onSelected: (selected) {
        if (selected) setState(() => _fontSize = size);
      },
    );
  }

  Widget _buildPreviewCanvas() {
    final fileName = 'Invoice_${widget.invoice.ticketNumber ?? widget.invoice.invoiceNumber}.pdf';
    return PdfPreview(
      key: ValueKey('$_fontSize-$_productFontSize-$_showDisclaimer-$_showLogo-$_template'),
      build: (PdfPageFormat format) async {
        if (_template == 'thermal') {
          final pdf = await ThermalReceiptTemplate.build(
            widget.invoice,
            widget.settings,
            _fontSize,
            _showDisclaimer,
            _showLogo,
          );
          return pdf.save();
        } else {
          final pdf = await A4InvoiceTemplate.build(
            widget.invoice,
            widget.settings,
            format,
            _fontSize,
            _showDisclaimer,
            _productFontSize,
            _showLogo,
          );
          return pdf.save();
        }
      },
      allowPrinting: false, // use the Print button (direct print + copies)
      allowSharing: true,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      pdfFileName: fileName,
      shareActionExtraSubject: 'Invoice ${widget.invoice.invoiceNumber}',
      shareActionExtraBody: 'Invoice ${widget.invoice.invoiceNumber} - ${widget.settings.shopName}',
    );
  }

  Widget _buildMobileLayout(Color border, Color textPrimary, Color textMuted, bool isDark) {
    return Column(
      children: [
        // Collapsible top toolbar for mobile
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkBackground : const Color(0xFFF8FAFC),
            border: Border(bottom: BorderSide(color: border)),
          ),
          child: Row(
            children: [
              Text('Logo:', style: TextStyle(fontSize: 11, color: textMuted)),
              const SizedBox(width: 4),
              ChoiceChip(
                label: Text(_showLogo ? 'ON' : 'OFF', style: const TextStyle(fontSize: 10)),
                selected: _showLogo,
                onSelected: (val) => setState(() => _showLogo = val),
              ),
              const SizedBox(width: 8),
              Text('Disclaimer:', style: TextStyle(fontSize: 11, color: textMuted)),
              const SizedBox(width: 4),
              ChoiceChip(
                label: Text(_showDisclaimer ? 'ON' : 'OFF', style: const TextStyle(fontSize: 10)),
                selected: _showDisclaimer,
                onSelected: (val) => setState(() => _showDisclaimer = val),
              ),
              const SizedBox(width: 12),
              Text('Size:', style: TextStyle(fontSize: 11, color: textMuted)),
              const SizedBox(width: 4),
              IconButton(
                onPressed: _fontSize > 7.0 ? () => setState(() => _fontSize -= 0.5) : null,
                icon: const Icon(Icons.remove, size: 16),
                visualDensity: VisualDensity.compact,
              ),
              Text('${_fontSize.toStringAsFixed(1)}pt', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: _fontSize < 12.0 ? () => setState(() => _fontSize += 0.5) : null,
                icon: const Icon(Icons.add, size: 16),
                visualDensity: VisualDensity.compact,
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _handleShare,
                icon: const Icon(Icons.share_outlined, size: 14),
                label: const Text('Share', style: TextStyle(fontSize: 11)),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<int>(
                tooltip: 'Copies',
                initialValue: _copies,
                onSelected: (val) => setState(() => _copies = val),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 1, child: Text('1 copy')),
                  PopupMenuItem(value: 2, child: Text('2 copies')),
                  PopupMenuItem(value: 3, child: Text('3 copies')),
                ],
                child: Chip(
                  label: Text('x$_copies', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                onPressed: _printing ? null : _handlePrint,
                icon: const Icon(Icons.print, size: 14),
                label: const Text('Print', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ),
        Expanded(child: _buildPreviewCanvas()),
      ],
    );
  }
}
