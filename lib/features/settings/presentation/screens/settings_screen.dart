import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../controllers/settings_controller.dart';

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
    final taxRate = double.tryParse(_taxRateController.text.trim()) ?? 5.0;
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
        );

    await ref.read(settingsProvider.notifier).updateSettings(newSettings);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
            Text(
              'Application & Shop Settings',
              style: AppTypography.heading(textPrimary).copyWith(fontSize: isMobile ? 20 : 22),
            ),
            const SizedBox(height: 4),
            Text('Configure shop details, tax rate %, invoice template, language, and theme.', style: AppTypography.caption(textMuted)),
            const SizedBox(height: 20),
            Divider(height: 1, color: border),
            const SizedBox(height: 20),

            SizedBox(
              width: isMobile ? double.infinity : 500,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Business Information', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w600, fontSize: 12)),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: 'Business Name *',
                    hintText: 'e.g. ALI MD SL',
                    controller: _shopNameController,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Subtitle / Tagline',
                    hintText: 'e.g. DISTRIBUCION',
                    controller: _shopSubtitleController,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'NIF / CIF / Tax ID',
                    hintText: 'e.g. B13646526',
                    controller: _shopNifController,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Phone Number',
                    hintText: 'e.g. 632192245',
                    controller: _shopContactController,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Address',
                    hintText: 'e.g. Calle rio tajuna n2 28500 Arganda del rey (Madrid)',
                    controller: _shopAddressController,
                  ),
                  const SizedBox(height: 20),
                  Divider(height: 1, color: border),
                  const SizedBox(height: 16),

                  Text('Application Language', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'es', label: Text('Español (Spanish)')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {_languageCode},
                    onSelectionChanged: (set) => setState(() => _languageCode = set.first),
                  ),
                  const SizedBox(height: 16),

                  Text('Invoice & Tax', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w600, fontSize: 12)),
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

                  Text('Appearance Theme', style: AppTypography.caption(textMuted).copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'system', label: Text('System')),
                      ButtonSegment(value: 'light', label: Text('Light')),
                      ButtonSegment(value: 'dark', label: Text('Dark')),
                    ],
                    selected: {_themeMode},
                    onSelectionChanged: (set) => setState(() => _themeMode = set.first),
                  ),
                  const SizedBox(height: 24),

                  AppButton.primary(
                    label: 'Save Settings',
                    icon: const Icon(Icons.save_outlined, size: 16),
                    onPressed: _saveSettings,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
