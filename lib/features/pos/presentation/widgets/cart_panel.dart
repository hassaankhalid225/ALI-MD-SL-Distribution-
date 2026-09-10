import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/widgets/empty_state.dart';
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
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: showBorder ? Border(right: BorderSide(color: border, width: 1.0)) : null,
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12.0),
            child: ClientSelectorHeader(),
          ),
          if (posState.editingPendingInvoice != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              color: Colors.amber.withValues(alpha: 0.16),
              child: Row(
                children: [
                  Icon(Icons.edit_note, color: Colors.amber[800], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Editing Pending Order: ${posState.editingPendingInvoice!.invoiceNumber} (${posState.editingPendingInvoice!.client?.name ?? "Customer"})',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.amber[900]),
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
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
          Flexible(
            child: posState.cartItems.isEmpty
                ? EmptyState(
                    title: 'Cart is empty',
                    message: showBorder
                        ? 'Tap a product card on the right to add items.'
                        : 'Switch to Products tab and tap a product to add.',
                    icon: Icons.shopping_bag_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: posState.cartItems.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: border.withValues(alpha: 0.5)),
                    itemBuilder: (context, index) {
                      return CartItemRow(item: posState.cartItems[index]);
                    },
                  ),
          ),
          if (!isMobile) ...[
            Divider(height: 1, color: border),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: QuickNumpad(),
            ),
          ],
          Divider(height: 1, color: border),
          const Padding(
            padding: EdgeInsets.all(12.0),
            child: OrderSummaryCard(),
          ),
        ],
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
