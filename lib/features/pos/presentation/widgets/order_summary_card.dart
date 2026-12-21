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
import '../../../../core/widgets/app_feedback.dart';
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
    final showBreakdown = posState.discount > 0 || (settings.taxRatePercent > 0 && posState.taxAmount > 0);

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
          // Subtotal, tax and discount only when there is a tax or a discount:
          // otherwise they repeat the total and take room from the ticket
          if (showBreakdown) ...[
            _buildCompactRow(ref.tr('subtotal'), CurrencyFormatter.format(posState.grossSubtotal, symbol: settings.currencySymbol), textPrimary, textMuted),
            if (settings.taxRatePercent > 0 && posState.taxAmount > 0)
              _buildCompactRow('${ref.tr("tax")} ${settings.taxRatePercent}%', CurrencyFormatter.format(posState.taxAmount, symbol: settings.currencySymbol), textPrimary, textMuted),
            if (posState.discount > 0)
              _buildCompactRow(
                ref.tr('discount'),
                '- ${CurrencyFormatter.format(posState.discount, symbol: settings.currencySymbol)}',
                AppColors.destructive,
                textMuted,
                onTap: () => _editDiscount(context, ref),
              ),
            const SizedBox(height: 4),
            Divider(height: 1, color: border.withValues(alpha: 0.5)),
            const SizedBox(height: 4),
          ],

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
                // Discount for the whole ticket
                IconButton(
                  tooltip: ref.tr('apply_discount'),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 30, height: 30),
                  iconSize: 17,
                  color: const Color(0xFF94A3B8),
                  disabledColor: const Color(0xFF475569),
                  icon: const Icon(Icons.percent),
                  onPressed: isCartEmpty ? null : () => _editDiscount(context, ref),
                ),
                Expanded(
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

          // Action buttons - 2x2 full-width grid with responsive heights and clear styling
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: AppButton.outline(
                    label: ref.tr('cancel_sale'),
                    icon: const Icon(Icons.cancel_outlined, size: 15),
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    fullWidth: true,
                    onPressed: (isCartEmpty && posState.editingPendingInvoice == null)
                        ? () => AppFeedback.showWarning(context, 'El carrito ya está vacío.')
                        : () async {
                            final isEditingPending = posState.editingPendingInvoice != null;
                            final pendingInv = posState.editingPendingInvoice;
                            final confirm = await showModalBottomSheet<bool>(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (context) => AppBottomSheet(
                                title: isEditingPending
                                    ? '¿Cancelar y eliminar pedido pendiente?'
                                    : ref.tr('cancel_sale_confirm_title'),
                                content: Text(
                                  isEditingPending
                                      ? '¿Deseas cancelar y eliminar definitivamente este pedido pendiente (${pendingInv!.invoiceNumber})? Se borrará de la lista de pedidos.'
                                      : ref.tr('cancel_sale_confirm_msg'),
                                ),
                                actions: [
                                  AppButton.ghost(label: ref.tr('no'), onPressed: () => Navigator.pop(context, false)),
                                  const SizedBox(width: 8),
                                  AppButton.destructive(label: ref.tr('yes'), onPressed: () => Navigator.pop(context, true)),
                                ],
                              ),
                            );
                            if (confirm == true && context.mounted) {
                              if (isEditingPending) {
                                final success = await posNotifier.deleteCurrentPendingInvoice(context);
                                if (success && context.mounted) {
                                  AppFeedback.showInfo(context, 'Pedido pendiente cancelado y eliminado.');
                                }
                              } else {
                                posNotifier.clearCart();
                                AppFeedback.showInfo(context, 'Venta cancelada. Carrito vaciado.');
                              }
                            }
                          },
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: AppButton.warning(
                    label: ref.tr('hold_sale'),
                    icon: const Icon(Icons.pause_circle_outline, size: 15),
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? () => AppFeedback.showWarning(context, 'El carrito está vacío. Agregue productos antes de guardar.')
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
                              final saved = await posNotifier.commitCheckout(context, markPending: true);
                              if (saved != null && context.mounted) {
                                AppFeedback.showSuccess(context, '✓ Pedido en espera guardado correctamente (${saved.invoiceNumber})');
                              }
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
                  height: 38,
                  child: AppButton.outline(
                    label: ref.tr('finalize_with_invoice'),
                    icon: const Icon(Icons.receipt_long_outlined, size: 15),
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? () => AppFeedback.showWarning(context, 'El carrito está vacío. Agregue productos para cobrar.')
                        : () async {
                            await posNotifier.commitCheckout(context, templateStyle: 'classic');
                          },
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: AppButton.primary(
                    label: ref.tr('finalize_sale'),
                    icon: const Icon(Icons.print_outlined, size: 15),
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    fullWidth: true,
                    onPressed: isCartEmpty
                        ? () => AppFeedback.showWarning(context, 'El carrito está vacío. Agregue productos para cobrar.')
                        : () async {
                            await posNotifier.commitCheckout(context, templateStyle: 'classic');
                          },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editDiscount(BuildContext context, WidgetRef ref) async {
    final posState = ref.read(posControllerProvider);
    final newDiscount = await CalculatorDialog.show(
      context,
      title: ref.tr('apply_discount'),
      initialValue: posState.discount,
      isInteger: false,
    );
    if (newDiscount == null || !context.mounted) return;
    if (newDiscount < 0) {
      AppFeedback.showError(context, 'El descuento no puede ser negativo.');
    } else if (newDiscount > posState.grossSubtotal) {
      AppFeedback.showError(
        context,
        'El descuento (€${newDiscount.toStringAsFixed(2)}) supera el subtotal (€${posState.grossSubtotal.toStringAsFixed(2)}).',
      );
    } else {
      ref.read(posControllerProvider.notifier).setDiscount(newDiscount);
      AppFeedback.showSuccess(context, 'Descuento de €${newDiscount.toStringAsFixed(2)} aplicado al ticket.');
    }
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
