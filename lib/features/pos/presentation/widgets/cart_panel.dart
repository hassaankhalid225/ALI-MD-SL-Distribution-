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
            color: const Color(0xFFF6CA38), // Classic Spanish POS yellow ticket background
            child: posState.cartItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.receipt_long, size: 40, color: const Color(0xFF78350F).withValues(alpha: 0.6)),
                          const SizedBox(height: 8),
                          Text(
                            ref.tr('cart_empty_title'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF78350F),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ref.tr('cart_empty_msg'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF92400E),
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
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      thickness: 0.5,
                      color: Color(0xFFE5B836),
                    ),
                    itemBuilder: (context, index) {
                      return CartItemRow(
                        item: posState.cartItems[index],
                        index: index,
                      );
                    },
                  ),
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
}
