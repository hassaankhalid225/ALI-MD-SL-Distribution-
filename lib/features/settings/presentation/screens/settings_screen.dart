import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/update/app_update_checker.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../controllers/settings_controller.dart';
import '../widgets/direct_print_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _shopNameController;
  late TextEditingController _shopSubtitleController;
  late TextEditingController _shopContactController;
  late TextEditingController _shopAddressController;
  late TextEditingController _shopNifController;
  late TextEditingController _taxRateController;
  late TextEditingController _currencyController;
  late String _defaultTemplate;
  late String _themeMode;
  late String _languageCode;
  late String _invoiceSection;
  late TextEditingController _sectionBaseYearController;
  late double _invoiceFontSize;
  late double _invoiceProductFontSize;
  late bool _showInvoiceDisclaimer;
  late bool _enableInvoiceEditEveryTime;
  late bool _showInvoiceLogo;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _shopNameController = TextEditingController(text: settings.shopName);
    _shopSubtitleController = TextEditingController(text: settings.shopSubtitle ?? '');
    _shopContactController = TextEditingController(text: settings.shopContact ?? '');
    _shopAddressController = TextEditingController(text: settings.shopAddress ?? '');
    _shopNifController = TextEditingController(text: settings.shopNif ?? '');
    _taxRateController = TextEditingController(text: settings.taxRatePercent.toString());
    _currencyController = TextEditingController(text: settings.currencySymbol);
    _sectionBaseYearController = TextEditingController(text: settings.sectionBaseYear.toString());
    _defaultTemplate = settings.defaultTemplate;
    _themeMode = settings.themeMode;
    _languageCode = settings.languageCode;
    _invoiceSection = settings.invoiceSection;
    _invoiceFontSize = settings.invoiceFontSize;
    _invoiceProductFontSize = settings.invoiceProductFontSize;
    _showInvoiceDisclaimer = settings.showInvoiceDisclaimer;
    _enableInvoiceEditEveryTime = settings.enableInvoiceEditEveryTime;
    _showInvoiceLogo = settings.showInvoiceLogo;
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _shopSubtitleController.dispose();
    _shopContactController.dispose();
    _shopAddressController.dispose();
    _shopNifController.dispose();
    _taxRateController.dispose();
    _currencyController.dispose();
    _sectionBaseYearController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final taxRate = double.tryParse(_taxRateController.text.trim()) ?? 0.0;
    final baseYear = int.tryParse(_sectionBaseYearController.text.trim()) ?? 2026;
    final newSettings = ref.read(settingsProvider).copyWith(
          shopName: _shopNameController.text.trim(),
          shopSubtitle: _shopSubtitleController.text.trim().isEmpty ? null : _shopSubtitleController.text.trim(),
          shopContact: _shopContactController.text.trim().isEmpty ? null : _shopContactController.text.trim(),
          shopAddress: _shopAddressController.text.trim().isEmpty ? null : _shopAddressController.text.trim(),
          shopNif: _shopNifController.text.trim().isEmpty ? null : _shopNifController.text.trim(),
          taxRatePercent: taxRate,
          currencySymbol: _currencyController.text.trim().isEmpty ? '€' : _currencyController.text.trim(),
          defaultTemplate: _defaultTemplate,
          themeMode: _themeMode,
          languageCode: _languageCode,
          invoiceSection: _invoiceSection,
          sectionBaseYear: baseYear,
          invoiceFontSize: _invoiceFontSize,
          invoiceProductFontSize: _invoiceProductFontSize,
          showInvoiceDisclaimer: _showInvoiceDisclaimer,
          enableInvoiceEditEveryTime: _enableInvoiceEditEveryTime,
          showInvoiceLogo: _showInvoiceLogo,
        );

    await ref.read(settingsProvider.notifier).updateSettings(newSettings);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.tr('settings_saved'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    if (_languageCode != settings.languageCode) {
      _languageCode = settings.languageCode;
    }
    final isDark = context.isDarkMode;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ref.tr('settings_title'),
                      style: AppTypography.heading(textPrimary).copyWith(fontSize: isMobile ? 20 : 22),
                    ),
                    const SizedBox(height: 4),
                    Text(ref.tr('settings_subtitle'), style: AppTypography.caption(textMuted)),
                  ],
                ),
                const AppReloadButton(),
              ],
            ),
            const SizedBox(height: 20),
            Divider(height: 1, color: border),
            const SizedBox(height: 20),

            SizedBox(
              width: isMobile ? double.infinity : 500,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ref.tr('business_info'), style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w600, fontSize: 12)),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: ref.tr('business_name'),
                    hintText: 'e.g. ALI MD SL',
                    controller: _shopNameController,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: ref.tr('subtitle_tagline'),
                    hintText: 'e.g. DISTRIBUCION',
                    controller: _shopSubtitleController,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: ref.tr('shop_nif'),
                    hintText: 'e.g. B13646526',
                    controller: _shopNifController,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: ref.tr('shop_phone'),
                    hintText: 'e.g. 632192245',
                    controller: _shopContactController,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: ref.tr('shop_address'),
                    hintText: 'e.g. Calle rio tajuna n2 28500 Arganda del rey (Madrid)',
                    controller: _shopAddressController,
                  ),
                  const SizedBox(height: 20),
                  Divider(height: 1, color: border),
                  const SizedBox(height: 16),

                  Text(ref.tr('language'), style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'es', label: Text(ref.tr('spanish'))),
                      ButtonSegment(value: 'en', label: Text(ref.tr('english'))),
                    ],
                    selected: {_languageCode},
                    onSelectionChanged: (set) async {
                      final newLang = set.first;
                      setState(() => _languageCode = newLang);
                      final current = ref.read(settingsProvider);
                      await ref.read(settingsProvider.notifier).updateSettings(current.copyWith(languageCode: newLang));
                    },
                  ),
                  const SizedBox(height: 16),

                  Text(ref.tr('invoice_tax'), style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w600, fontSize: 12)),
                  const SizedBox(height: 10),
                  if (isMobile) ...[
                    AppTextField(
                      label: 'Tax Rate (%)',
                      controller: _taxRateController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Currency Symbol',
                      controller: _currencyController,
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Tax Rate (%)',
                            controller: _taxRateController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            label: 'Currency Symbol',
                            controller: _currencyController,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),

                  Text('Default Invoice Print Template', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'classic', label: Text('Classic A4')),
                      ButtonSegment(value: 'thermal', label: Text('Thermal')),
                    ],
                    selected: {_defaultTemplate},
                    onSelectionChanged: (set) => setState(() => _defaultTemplate = set.first),
                  ),
                  const SizedBox(height: 18),

                  // 1. Invoice Header & Customer Details Font Size (Compact)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Header & Customer Info Size', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w600)),
                          Text('Top invoice metadata & customer box (compact)', style: TextStyle(fontSize: 10.5, color: textMuted)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          '${_invoiceFontSize.toStringAsFixed(1)} pt',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _invoiceFontSize > 6.5
                            ? () => setState(() => _invoiceFontSize = (_invoiceFontSize - 0.5).clamp(6.5, 11.0))
                            : null,
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        tooltip: 'Decrease Font Size',
                        visualDensity: VisualDensity.compact,
                      ),
                      Expanded(
                        child: Slider(
                          value: _invoiceFontSize,
                          min: 6.5,
                          max: 11.0,
                          divisions: 9,
                          label: '${_invoiceFontSize.toStringAsFixed(1)} pt',
                          onChanged: (val) => setState(() => _invoiceFontSize = val),
                        ),
                      ),
                      IconButton(
                        onPressed: _invoiceFontSize < 11.0
                            ? () => setState(() => _invoiceFontSize = (_invoiceFontSize + 0.5).clamp(6.5, 11.0))
                            : null,
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                        tooltip: 'Increase Font Size',
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildFontSizeChip('Compact (7.5)', 7.5),
                      _buildFontSizeChip('Normal (8.0)', 8.0),
                      _buildFontSizeChip('Medium (8.5)', 8.5),
                      _buildFontSizeChip('Large (9.5)', 9.5),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 2. Invoice Products Table Font Size (Large & Readable)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Products Table Font Size', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w600)),
                          Text('Product names, quantities, and prices (large & readable)', style: TextStyle(fontSize: 10.5, color: textMuted)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFF6CA38)),
                        ),
                        child: Text(
                          '${_invoiceProductFontSize.toStringAsFixed(1)} pt',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _invoiceProductFontSize > 8.5
                            ? () => setState(() => _invoiceProductFontSize = (_invoiceProductFontSize - 0.5).clamp(8.5, 15.0))
                            : null,
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        tooltip: 'Decrease Product Font Size',
                        visualDensity: VisualDensity.compact,
                      ),
                      Expanded(
                        child: Slider(
                          value: _invoiceProductFontSize,
                          min: 8.5,
                          max: 15.0,
                          divisions: 13,
                          label: '${_invoiceProductFontSize.toStringAsFixed(1)} pt',
                          onChanged: (val) => setState(() => _invoiceProductFontSize = val),
                        ),
                      ),
                      IconButton(
                        onPressed: _invoiceProductFontSize < 15.0
                            ? () => setState(() => _invoiceProductFontSize = (_invoiceProductFontSize + 0.5).clamp(8.5, 15.0))
                            : null,
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                        tooltip: 'Increase Product Font Size',
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildProductFontSizeChip('Medium (10.0)', 10.0),
                      _buildProductFontSizeChip('Large (11.0)', 11.0),
                      _buildProductFontSizeChip('Extra (12.0)', 12.0),
                      _buildProductFontSizeChip('Super (13.5)', 13.5),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Show Logo on Invoices Toggle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.image_outlined,
                          size: 22,
                          color: _showInvoiceLogo ? Colors.teal : textMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Show Logo on Invoices: ${_showInvoiceLogo ? "Yes (ON)" : "No (OFF)"}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Display company logo header on printed and exported invoices by default.',
                                style: TextStyle(fontSize: 11, color: textMuted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _showInvoiceLogo,
                          onChanged: (val) => setState(() => _showInvoiceLogo = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Show Disclaimer on Invoices Toggle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Show Disclaimer: ${_showInvoiceDisclaimer ? "Yes (ON)" : "No (OFF)"}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Print warranty, tax notice, and inspection disclaimer box at the bottom of the invoice.',
                                style: TextStyle(fontSize: 11, color: textMuted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _showInvoiceDisclaimer,
                          onChanged: (val) => setState(() => _showInvoiceDisclaimer = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Every Time Invoice Edit Toggle (Enable / Disable)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _enableInvoiceEditEveryTime ? Colors.blue.withValues(alpha: 0.5) : border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_document,
                          size: 22,
                          color: _enableInvoiceEditEveryTime ? Colors.blueAccent : textMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Every Time Invoice Edit: ${_enableInvoiceEditEveryTime ? "Enabled" : "Disabled"}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _enableInvoiceEditEveryTime
                                    ? 'Active: Every time an invoice is created, opens the preview dialog so you can edit font size and disclaimer before printing.'
                                    : 'Disabled: Automatically generates and prints invoices immediately using the font size (${_invoiceFontSize.toStringAsFixed(1)} pt) and disclaimer (${_showInvoiceDisclaimer ? "Yes" : "No"}) selected above.',
                                style: TextStyle(fontSize: 11, color: textMuted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _enableInvoiceEditEveryTime,
                          onChanged: (val) => setState(() => _enableInvoiceEditEveryTime = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Browser only: print without Chrome's own print window
                  const DirectPrintCard(),
                  const SizedBox(height: 16),

                  // Billing Section / Serie (A to Z)
                  Text('Billing Section / Serie (A - Z)', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(
                    'Sections change automatically each year (A to Z). Sales always stay in the current year section. Past years are read-only archives, and future years are locked.',
                    style: TextStyle(fontSize: 11, color: textMuted),
                  ),
                  const SizedBox(height: 10),
                  Consumer(
                    builder: (context, ref, _) {
                      final db = ref.watch(dbServiceProvider);
                      final count = db.getInvoiceCountForSection(_invoiceSection);
                      final nextSeq = db.getNextSectionSequence(_invoiceSection);
                      final currentYear = DateTime.now().year;

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.deepPurpleAccent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Active Section: $_invoiceSection ($currentYear)',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurpleAccent, fontSize: 13),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Next: $_invoiceSection-$nextSeq',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13),
                                ),
                                const Spacer(),
                                Text(
                                  '$count issued',
                                  style: TextStyle(fontSize: 12, color: textMuted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: 'Starting Year for Section A',
                              hintText: 'e.g. 2026',
                              controller: _sectionBaseYearController,
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Automatic Rollover: Year ${int.tryParse(_sectionBaseYearController.text) ?? 2026} = Section A, ${(int.tryParse(_sectionBaseYearController.text) ?? 2026) + 1} = Section B, etc.',
                              style: TextStyle(fontSize: 11, color: textMuted),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  Text(ref.tr('appearance_theme'), style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'system', label: Text(ref.tr('theme_system'))),
                      ButtonSegment(value: 'light', label: Text(ref.tr('theme_light'))),
                      ButtonSegment(value: 'dark', label: Text(ref.tr('theme_dark'))),
                    ],
                    selected: {_themeMode},
                    onSelectionChanged: (set) => setState(() => _themeMode = set.first),
                  ),
                  const SizedBox(height: 24),

                  AppButton.primary(
                    label: ref.tr('save_settings'),
                    icon: const Icon(Icons.save_outlined, size: 16),
                    onPressed: _saveSettings,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Versión del programa: $appVersionText',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFontSizeChip(String label, double size) {
    final isSelected = (_invoiceFontSize - size).abs() < 0.25;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? (isDark ? AppColors.darkOnSecondary : Colors.white) : null,
        ),
      ),
      selected: isSelected,
      selectedColor: isDark ? AppColors.darkSecondary : const Color(0xFF18181B),
      onSelected: (selected) {
        if (selected) setState(() => _invoiceFontSize = size);
      },
    );
  }

  Widget _buildProductFontSizeChip(String label, double size) {
    final isSelected = (_invoiceProductFontSize - size).abs() < 0.25;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? const Color(0xFF78350F) : null,
        ),
      ),
      selected: isSelected,
      selectedColor: const Color(0xFFFDE68A),
      onSelected: (selected) {
        if (selected) setState(() => _invoiceProductFontSize = size);
      },
    );
  }
}
