import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../controllers/pos_controller.dart';
import 'cart_item_row.dart';
import 'client_selector_header.dart';
import 'order_summary_card.dart';
import 'pos_action_bar.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';

class CartPanel extends ConsumerWidget {
  final bool showBorder;

  const CartPanel({super.key, this.showBorder = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posState = ref.watch(posControllerProvider);
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: showBorder ? Border(right: BorderSide(color: border, width: 1.0)) : null,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          Widget headerSection = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                child: ClientSelectorHeader(),
              ),
              if (posState.editingPendingInvoice != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  color: Colors.amber.withValues(alpha: 0.16),
                  child: Row(
                    children: [
                      Icon(Icons.edit_note, color: Colors.amber[800], size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Editing Pending Order: ${posState.editingPendingInvoice!.invoiceNumber} (${posState.editingPendingInvoice!.client?.name ?? "Customer"})',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.amber[900]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Cancel and delete pending order button
                      InkWell(
                        onTap: () async {
                          final confirm = await showModalBottomSheet<bool>(
                            context: context,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => AppBottomSheet(
                              title: '¿Cancelar y eliminar pedido pendiente?',
                              content: Text(
                                '¿Deseas cancelar y eliminar definitivamente este pedido pendiente (${posState.editingPendingInvoice!.invoiceNumber})? Se borrará de la lista de pedidos.',
                              ),
                              actions: [
                                AppButton.ghost(label: 'No', onPressed: () => Navigator.pop(ctx, false)),
                                const SizedBox(width: 8),
                                AppButton.destructive(label: 'Sí, Eliminar', onPressed: () => Navigator.pop(ctx, true)),
                              ],
                            ),
                          );
                          if (confirm == true && context.mounted) {
                            final success = await ref.read(posControllerProvider.notifier).deleteCurrentPendingInvoice(context);
                            if (success && context.mounted) {
                              AppFeedback.showInfo(context, 'Pedido pendiente cancelado y eliminado.');
                            }
                          }
                        },
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: Colors.red[700],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.delete_outline, color: Colors.white, size: 12),
                              SizedBox(width: 3),
                              Text(
                                'Cancelar Pedido',
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          ref.read(posControllerProvider.notifier).cancelEditingPendingInvoice();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Exited pending order editing mode.')),
                          );
                        },
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: Colors.amber[800],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Exit Edit',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Divider(height: 1, color: border),
              if (!isMobile)
                Container(
                  color: const Color(0xFF334155),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 22,
                        child: Text(
                          '#',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ref.tr('product'),
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 64,
                        child: Text(
                          ref.tr('price'),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 42,
                        child: Text(
                          ref.tr('qty'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 66,
                        child: Text(
                          ref.tr('total'),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 23),
                    ],
                  ),
                ),
              Divider(height: 1, color: border),
            ],
          );

          Widget cartItemsView = Container(
            color: isDark ? const Color(0xFF18181B) : const Color(0xFFFEF9C3), // Soft 30% light yellow ticket background
            child: posState.cartItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.receipt_long, size: 40, color: (isDark ? Colors.amber : const Color(0xFFD97706)).withValues(alpha: 0.5)),
                          const SizedBox(height: 8),
                          Text(
                            ref.tr('cart_empty_title'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF92400E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ref.tr('cart_empty_msg'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.darkTextMuted : const Color(0xFFB45309),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: posState.cartItems.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      thickness: 0.5,
                      color: isDark ? AppColors.darkBorder : const Color(0xFFFDE68A),
                    ),
                    itemBuilder: (context, index) {
                      return CartItemRow(
                        item: posState.cartItems[index],
                        index: index,
                      );
                    },
                  ),
          );

          Widget footerSection = SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isMobile) ...[
                  Divider(height: 1, color: border),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    child: QuickNumpad(),
                  ),
                ],
                Divider(height: 1, color: border),
                const Padding(
                  padding: EdgeInsets.only(left: 8, right: 8, top: 4, bottom: 8),
                  child: OrderSummaryCard(),
                ),
              ],
            ),
          );

          return Column(
            children: [
              headerSection,
              Expanded(child: cartItemsView),
              footerSection,
            ],
          );
        },
      ),
    );
  }
}
