import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/calculator_dialog.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';

class OrderSummaryCard extends ConsumerWidget {
  const OrderSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posState = ref.watch(posControllerProvider);
    final posNotifier = ref.read(posControllerProvider.notifier);
    final settings = ref.watch(settingsProvider);

    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final isCartEmpty = posState.cartItems.isEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: AppRadiiShadows.borderRadiusMd,
        border: Border.all(color: border, width: 1.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Subtotal + Tax + Discount in compact rows
          _buildCompactRow(ref.tr('subtotal'), CurrencyFormatter.format(posState.grossSubtotal, symbol: settings.currencySymbol), textPrimary, textMuted),
          if (settings.taxRatePercent > 0)
            _buildCompactRow('${ref.tr("tax")} ${settings.taxRatePercent}%', CurrencyFormatter.format(posState.taxAmount, symbol: settings.currencySymbol), textPrimary, textMuted),
          _buildCompactRow(
            ref.tr('discount'),
            '- ${CurrencyFormatter.format(posState.discount, symbol: settings.currencySymbol)}',
            posState.discount > 0 ? AppColors.destructive : textPrimary,
            textMuted,
            onTap: isCartEmpty
                ? null
                : () async {
                    final newDiscount = await CalculatorDialog.show(
                      context,
                      title: ref.tr('apply_discount'),
                      initialValue: posState.discount,
                      isInteger: false,
                    );
                    if (newDiscount != null) {
                      posNotifier.setDiscount(newDiscount);
                    }
                  },
          ),

          const SizedBox(height: 4),
          Divider(height: 1, color: border.withValues(alpha: 0.5)),
          const SizedBox(height: 4),

          // Net Total - highlighted box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: AppRadiiShadows.borderRadiusMd,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ref.tr('total_capital'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF94A3B8)),
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      CurrencyFormatter.format(posState.netTotalPayable, symbol: settings.currencySymbol),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Action buttons - 2x2 full-width grid with clear semantics
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: AppButton.outline(
                    label: ref.tr('cancel_sale'),
                    icon: const Icon(Icons.cancel_outlined, size: 15),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () async {
                            final confirm = await showModalBottomSheet<bool>(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AppBottomSheet(
                                title: ref.tr('cancel_sale_confirm_title'),
                                content: Text(ref.tr('cancel_sale_confirm_msg')),
                                actions: [
                                  AppButton.ghost(label: ref.tr('no'), onPressed: () => Navigator.pop(context, false)),
                                  const SizedBox(width: 8),
                                  AppButton.destructive(label: ref.tr('yes'), onPressed: () => Navigator.pop(context, true)),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              posNotifier.clearCart();
                            }
                          },
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: AppButton.warning(
                    label: ref.tr('hold_sale'),
                    icon: const Icon(Icons.pause_circle_outline, size: 15),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () async {
                            final confirm = await showModalBottomSheet<bool>(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AppBottomSheet(
                                title: ref.tr('hold_sale_confirm_title'),
                                content: Text(ref.tr('hold_sale_confirm_msg')),
                                actions: [
                                  AppButton.ghost(label: ref.tr('no'), onPressed: () => Navigator.pop(context, false)),
                                  const SizedBox(width: 8),
                                  AppButton.primary(label: ref.tr('yes'), onPressed: () => Navigator.pop(context, true)),
                                ],
                              ),
                            );
                            if (confirm == true && context.mounted) {
                              await posNotifier.commitCheckout(context, markPending: true);
                            }
                          },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: AppButton.outline(
                    label: ref.tr('finalize_with_invoice'),
                    icon: const Icon(Icons.receipt_long_outlined, size: 15),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () async => await posNotifier.commitCheckout(context, templateStyle: 'classic'),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: AppButton.primary(
                    label: ref.tr('finalize_sale'),
                    icon: const Icon(Icons.print_outlined, size: 15),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () async => await posNotifier.commitCheckout(context, templateStyle: 'classic'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactRow(String label, String value, Color textPrimary, Color textMuted, {VoidCallback? onTap}) {
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.caption(textMuted)),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTypography.mono(textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );

    if (onTap != null) {
      return InkWell(onTap: onTap, child: row);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: row,
    );
  }
}
