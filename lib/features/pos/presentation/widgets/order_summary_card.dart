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
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: AppRadiiShadows.borderRadiusMd,
        border: Border.all(color: border, width: 1.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Subtotal + Tax + Discount in compact rows
          _buildCompactRow('Subtotal', CurrencyFormatter.format(posState.grossSubtotal, symbol: settings.currencySymbol), textPrimary, textMuted),
          if (settings.taxRatePercent > 0)
            _buildCompactRow('Tax ${settings.taxRatePercent}%', CurrencyFormatter.format(posState.taxAmount, symbol: settings.currencySymbol), textPrimary, textMuted),
          _buildCompactRow(
            'Discount',
            '- ${CurrencyFormatter.format(posState.discount, symbol: settings.currencySymbol)}',
            posState.discount > 0 ? AppColors.destructive : textPrimary,
            textMuted,
            onTap: isCartEmpty
                ? null
                : () async {
                    final newDiscount = await CalculatorDialog.show(
                      context,
                      title: 'Apply Discount',
                      initialValue: posState.discount,
                      isInteger: false,
                    );
                    if (newDiscount != null) {
                      posNotifier.setDiscount(newDiscount);
                    }
                  },
          ),

          const SizedBox(height: 6),
          Divider(height: 1, color: border.withValues(alpha: 0.5)),
          const SizedBox(height: 6),

          // Net Total - highlighted box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary).withValues(alpha: 0.12),
              borderRadius: AppRadiiShadows.borderRadiusMd,
              border: Border.all(
                color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary).withValues(alpha: 0.4),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TOTAL',
                  style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      CurrencyFormatter.format(posState.netTotalPayable, symbol: settings.currencySymbol),
                      style: AppTypography.mono(
                        isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Action buttons - 2x2 full-width grid with clear semantics
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: AppButton.outline(
                    label: 'Cancelar Venta',
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () async {
                            final confirm = await showModalBottomSheet<bool>(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AppBottomSheet(
                                title: '¿Desea cancelar la venta actual?',
                                content: const Text('Se borraran todos los productos seleccionados del carrito.'),
                                actions: [
                                  AppButton.ghost(label: 'NO', onPressed: () => Navigator.pop(context, false)),
                                  const SizedBox(width: 8),
                                  AppButton.destructive(label: 'SÍ', onPressed: () => Navigator.pop(context, true)),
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
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: AppButton.warning(
                    label: 'Dejar Pendiente',
                    icon: const Icon(Icons.pause_circle_outline, size: 16),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () async {
                            final confirm = await showModalBottomSheet<bool>(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AppBottomSheet(
                                title: 'Dejar Pendiente',
                                content: const Text('El pedido se guardara como pendiente y se despejara la pantalla.'),
                                actions: [
                                  AppButton.ghost(label: 'NO', onPressed: () => Navigator.pop(context, false)),
                                  const SizedBox(width: 8),
                                  AppButton.primary(label: 'SÍ', onPressed: () => Navigator.pop(context, true)),
                                ],
                              ),
                            );
                            if (confirm == true && context.mounted) {
                              await posNotifier.commitCheckout(context, markPending: true);
                              posNotifier.clearCart();
                            }
                          },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: AppButton.outline(
                    label: 'Finalizar con Factura',
                    icon: const Icon(Icons.receipt_long_outlined, size: 16),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () => posNotifier.commitCheckout(context, templateStyle: 'classic'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: AppButton.primary(
                    label: 'Finalizar Venta',
                    icon: const Icon(Icons.print_outlined, size: 16),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? null
                        : () => posNotifier.commitCheckout(context, templateStyle: 'thermal'),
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
