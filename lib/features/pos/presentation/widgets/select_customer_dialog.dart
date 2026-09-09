import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../client/presentation/widgets/register_client_dialog.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';

class SelectCustomerDialog extends ConsumerStatefulWidget {
  const SelectCustomerDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const SelectCustomerDialog(),
    );
    return result ?? false;
  }

  @override
  ConsumerState<SelectCustomerDialog> createState() => _SelectCustomerDialogState();
}

class _SelectCustomerDialogState extends ConsumerState<SelectCustomerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);

    final allClients = db.getClients();
    final filteredClients = _query.isEmpty
        ? allClients
        : allClients.where((c) {
            final q = _query.toLowerCase();
            return c.name.toLowerCase().contains(q) ||
                c.phoneNumber.contains(q) ||
                c.city.toLowerCase().contains(q) ||
                (c.shopName?.toLowerCase().contains(q) ?? false) ||
                (c.cnic?.toLowerCase().contains(q) ?? false);
          }).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadiiShadows.borderRadiusLg),
      backgroundColor: cardBg,
      child: Container(
        width: 520,
        constraints: const BoxConstraints(maxHeight: 620),
        padding: const EdgeInsets.all(20),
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
                  child: Icon(Icons.person_pin_outlined, color: primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Customer to Finalize',
                        style: AppTypography.heading(textPrimary).copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Customer selection is required to generate this invoice.',
                        style: AppTypography.caption(textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.of(context).pop(false),
                  tooltip: 'Cancel',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: border),
            const SizedBox(height: 16),

            // Search bar & Register Button
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    hintText: 'Search by name, phone, city, NIE...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (val) => setState(() => _query = val.trim()),
                  ),
                ),
                const SizedBox(width: 10),
                AppButton.primary(
                  label: 'New Customer',
                  icon: const Icon(Icons.person_add_alt_1, size: 16),
                  onPressed: () async {
                    await RegisterClientDialog.show(context);
                    if (context.mounted) {
                      final updatedSelected = ref.read(posControllerProvider).selectedClient;
                      if (updatedSelected != null) {
                        Navigator.of(context).pop(true);
                      } else {
                        setState(() {});
                      }
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Customer List
            Flexible(
              child: filteredClients.isEmpty
                  ? Container(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person_off_outlined, size: 40, color: textMuted),
                          const SizedBox(height: 10),
                          Text(
                            'No matching customers found',
                            style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Click "New Customer" to register this client.',
                            style: AppTypography.caption(textMuted),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: filteredClients.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: border.withValues(alpha: 0.5)),
                      itemBuilder: (context, index) {
                        final client = filteredClients[index];
                        final hasBalance = client.balance > 0;

                        return InkWell(
                          onTap: () {
                            ref.read(posControllerProvider.notifier).selectClient(client);
                            Navigator.of(context).pop(true);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: primary.withValues(alpha: 0.12),
                                  child: Text(
                                    client.name.isNotEmpty ? client.name[0].toUpperCase() : 'C',
                                    style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        client.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${client.phoneNumber}${client.fullAddress.isNotEmpty ? " \u00b7 ${client.fullAddress}" : ""}',
                                        style: TextStyle(fontSize: 12, color: textMuted),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (hasBalance)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.redAccent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                                        ),
                                        child: Text(
                                          'Debt: ${CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol)}',
                                          style: const TextStyle(
                                            color: Colors.redAccent,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: primary,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Select',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            const SizedBox(height: 16),
            Divider(height: 1, color: border),
            const SizedBox(height: 12),

            // Cancel action
            Align(
              alignment: Alignment.centerRight,
              child: AppButton.ghost(
                label: 'Cancel Checkout',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
