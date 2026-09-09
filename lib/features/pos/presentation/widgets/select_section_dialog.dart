import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import 'past_section_invoices_dialog.dart';

class SelectSectionDialog extends ConsumerWidget {
  const SelectSectionDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const SelectSectionDialog(),
    );
  }

  static const List<String> _letters = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.isDarkMode;
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);

    final bg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final cardBg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    final currentYear = DateTime.now().year;
    final activeSection = settings.getEffectiveSection();
    final activeYear = settings.getYearForSection(activeSection);
    final activeNextSeq = db.getNextSectionSequence(activeSection);
    final activeCount = db.getInvoiceCountForSection(activeSection);

    return Dialog(
      backgroundColor: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border),
      ),
      child: Container(
        width: 720,
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.layers_outlined, color: primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Annual Billing Sections (A - Z)',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textPrimary),
                      ),
                      Text(
                        'Sections change automatically every year. Sales always stay in the current section.',
                        style: TextStyle(fontSize: 12, color: textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, size: 18, color: textMuted),
                  splashRadius: 18,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: border),
            const SizedBox(height: 14),

            // Active Section Spotlight Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primary.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Section $activeSection',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'CURRENT ACTIVE SECTION (Year $activeYear)',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primary),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'ACTIVE FOR BILLING',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.green),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Next Invoice: $activeSection-$activeNextSeq  ·  $activeCount invoices issued so far in $activeYear',
                          style: TextStyle(fontSize: 12, color: textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Legend / Instructions
            Row(
              children: [
                _buildLegendItem(color: primary, label: 'Current Active', isDark: isDark),
                const SizedBox(width: 16),
                _buildLegendItem(color: Colors.blueGrey, label: 'Past (Read-Only Archive)', isDark: isDark),
                const SizedBox(width: 16),
                _buildLegendItem(color: Colors.grey.shade400, label: 'Future (Locked)', isDark: isDark, icon: Icons.lock_outline),
              ],
            ),
            const SizedBox(height: 12),

            // Alphabet Grid
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: GridView.builder(
                shrinkWrap: true,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.25,
                ),
                itemCount: _letters.length,
                itemBuilder: (context, index) {
                  final letter = _letters[index];
                  final sectionYear = settings.getYearForSection(letter);
                  final isCurrent = letter == activeSection;
                  final isPast = sectionYear < currentYear;
                  final isFuture = sectionYear > currentYear;
                  final count = db.getInvoiceCountForSection(letter);

                  Color tileBorder = border;
                  Color tileBg = cardBg;
                  Color textColor = textPrimary;
                  Widget statusBadge = const SizedBox.shrink();

                  if (isCurrent) {
                    tileBorder = primary;
                    tileBg = primary.withValues(alpha: 0.14);
                    textColor = primary;
                    statusBadge = Text(
                      'ACTIVE',
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: primary),
                    );
                  } else if (isPast) {
                    tileBorder = Colors.blueGrey.withValues(alpha: 0.4);
                    tileBg = isDark ? Colors.blueGrey.withValues(alpha: 0.1) : const Color(0xFFECEFF1);
                    textColor = isDark ? Colors.blueGrey.shade200 : Colors.blueGrey.shade800;
                    statusBadge = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.history, size: 10, color: Colors.blueGrey),
                        const SizedBox(width: 2),
                        Text(
                          '$sectionYear · $count inv',
                          style: const TextStyle(fontSize: 8.5, color: Colors.blueGrey, fontWeight: FontWeight.w600),
                        ),
                      ],
                    );
                  } else if (isFuture) {
                    tileBorder = border.withValues(alpha: 0.4);
                    tileBg = cardBg.withValues(alpha: 0.4);
                    textColor = textMuted.withValues(alpha: 0.5);
                    statusBadge = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock, size: 9, color: textMuted.withValues(alpha: 0.6)),
                        const SizedBox(width: 2),
                        Text(
                          '$sectionYear',
                          style: TextStyle(fontSize: 9, color: textMuted.withValues(alpha: 0.6)),
                        ),
                      ],
                    );
                  }

                  return InkWell(
                    onTap: () {
                      if (isPast) {
                        // Open Past Section Invoices Archive Dialog
                        PastSectionInvoicesDialog.show(context, section: letter, year: sectionYear);
                      } else if (isFuture) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Section $letter is locked. It will automatically unlock in year $sectionYear.'),
                            backgroundColor: Colors.blueGrey,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      } else {
                        // Current section: already active
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Section $letter is currently active for all POS sales and billing.'),
                            backgroundColor: primary,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      decoration: BoxDecoration(
                        color: tileBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: tileBorder, width: isCurrent ? 1.8 : 1.0),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                letter,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              if (isCurrent) ...[
                                const SizedBox(width: 3),
                                Icon(Icons.check_circle, size: 13, color: primary),
                              ] else if (isFuture) ...[
                                const SizedBox(width: 3),
                                Icon(Icons.lock, size: 12, color: textMuted.withValues(alpha: 0.5)),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          statusBadge,
                          if (isPast) ...[
                            const SizedBox(height: 2),
                            const Text(
                              'View Invoices',
                              style: TextStyle(fontSize: 8, color: Colors.blueGrey, decoration: TextDecoration.underline),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: border),
            const SizedBox(height: 10),

            // Footer note
            Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Yearly Rule: Sales are permanently locked to current year $currentYear ($activeSection). Past sections are view-only archives. Future sections cannot be opened.',
                    style: TextStyle(fontSize: 11, color: textMuted),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildLegendItem({
    required Color color,
    required String label,
    required bool isDark,
    IconData? icon,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 12, color: color)
        else
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: color),
        ),
      ],
    );
  }
}
