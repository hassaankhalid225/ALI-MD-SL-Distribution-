import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../controllers/pos_controller.dart';
import 'cart_item_row.dart';
import 'client_selector_header.dart';
import 'order_summary_card.dart';
import 'pos_action_bar.dart';

class CartPanel extends ConsumerWidget {
  final bool showBorder;

  const CartPanel({super.key, this.showBorder = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posState = ref.watch(posControllerProvider);
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: showBorder ? Border(right: BorderSide(color: border, width: 1.0)) : null,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isHeightConstrained = constraints.maxHeight < 560;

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
                  color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary).withValues(alpha: 0.08),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  child: Row(
                    children: [
                      _headerCell('Product', flex: 3, isDark: isDark),
                      _headerCell('Price', flex: 2, align: TextAlign.right, isDark: isDark),
                      _headerCell('Qty', flex: 1, align: TextAlign.center, isDark: isDark),
                      _headerCell('Total', flex: 2, align: TextAlign.right, isDark: isDark),
                      _headerCell('', flex: 1, isDark: isDark),
                    ],
                  ),
                ),
              Divider(height: 1, color: border),
            ],
          );

          Widget cartItemsView = posState.cartItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shopping_bag_outlined, size: 32, color: textMuted),
                        const SizedBox(height: 6),
                        Text(
                          'Cart is empty',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap products on the right to add items',
                          style: TextStyle(fontSize: 10.5, color: textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  itemCount: posState.cartItems.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: border.withValues(alpha: 0.5)),
                  itemBuilder: (context, index) {
                    return CartItemRow(item: posState.cartItems[index]);
                  },
                );

          Widget footerSection = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMobile) ...[
                Divider(height: 1, color: border),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: QuickNumpad(),
                ),
              ],
              Divider(height: 1, color: border),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: OrderSummaryCard(),
              ),
            ],
          );

          if (isHeightConstrained) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  headerSection,
                  SizedBox(
                    height: 150,
                    child: cartItemsView,
                  ),
                  footerSection,
                ],
              ),
            );
          }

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

  Widget _headerCell(String text, {int flex = 1, TextAlign align = TextAlign.left, required bool isDark}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
          color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
        ),
      ),
    );
  }
}
