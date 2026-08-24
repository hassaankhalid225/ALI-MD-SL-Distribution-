import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/widgets/empty_state.dart';
import '../controllers/pos_controller.dart';
import 'cart_item_row.dart';
import 'client_selector_header.dart';
import 'order_summary_card.dart';

class CartPanel extends ConsumerWidget {
  final bool showBorder;

  const CartPanel({super.key, this.showBorder = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posState = ref.watch(posControllerProvider);
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: showBorder ? Border(left: BorderSide(color: border, width: 1.0)) : null,
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: ClientSelectorHeader(),
          ),
          Divider(height: 1, color: border),
          Flexible(
            child: posState.cartItems.isEmpty
                ? EmptyState(
                    title: 'Cart is empty',
                    message: showBorder
                        ? 'Tap a product card on the left to add items.'
                        : 'Switch to Products tab and tap a product to add.',
                    icon: Icons.shopping_bag_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: posState.cartItems.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: border.withValues(alpha: 0.5)),
                    itemBuilder: (context, index) {
                      return CartItemRow(item: posState.cartItems[index]);
                    },
                  ),
          ),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: OrderSummaryCard(),
          ),
        ],
      ),
    );
  }
}
