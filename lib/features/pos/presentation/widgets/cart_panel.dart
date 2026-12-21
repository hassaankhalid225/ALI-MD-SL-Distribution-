import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../data/models/pos_checkout_state.dart';
import '../controllers/pos_controller.dart';
import 'cart_item_row.dart';
import 'client_selector_header.dart';
import 'order_summary_card.dart';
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: CartColumns.index,
                        child: Text(
                          '#',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ref.tr('product'),
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: CartColumns.price,
                        child: Text(
                          ref.tr('price'),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: CartColumns.qty,
                        child: Text(
                          ref.tr('qty'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: CartColumns.total,
                        child: Text(
                          ref.tr('total'),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: CartColumns.remove),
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
                : const _CartItemsList(),
          );

          Widget footerSection = SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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

/// The ticket lines. New lines are added at the bottom; when a product is
/// added or its quantity changes, the list scrolls by itself so that line is
/// in view (older lines move up) and the cashier never has to scroll.
class _CartItemsList extends ConsumerStatefulWidget {
  const _CartItemsList();

  @override
  ConsumerState<_CartItemsList> createState() => _CartItemsListState();
}

class _CartItemsListState extends ConsumerState<_CartItemsList> {
  final _scroll = ScrollController();
  final _rowKeys = <int, GlobalKey>{};

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _follow(PosCheckoutState? previous, PosCheckoutState next) {
    if (previous == null || next.cartItems.isEmpty) return;

    // Another pending order loaded for editing: start from its first line
    if (previous.editingPendingInvoice?.id != next.editingPendingInvoice?.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
      return;
    }

    // The line that was added, or whose quantity changed
    final before = {for (final item in previous.cartItems) item.product.id: item.quantity};
    int? index;
    for (var i = 0; i < next.cartItems.length; i++) {
      final item = next.cartItems[i];
      if (before[item.product.id] != item.quantity) index = i;
    }
    if (index == null) return;
    final target = index;
    final productId = next.cartItems[target].product.id;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(productId, target, next.cartItems.length));
  }

  void _reveal(int productId, int index, int count, {bool retried = false}) {
    if (!mounted || !_scroll.hasClients) return;
    final rowContext = _rowKeys[productId]?.currentContext;
    if (rowContext != null) {
      // Each call scrolls only when the line is cut off at that edge
      const duration = Duration(milliseconds: 180);
      Scrollable.ensureVisible(rowContext,
          duration: duration, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      Scrollable.ensureVisible(rowContext,
          duration: duration, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
      return;
    }
    if (retried) return;
    // The line is far out of view and not built yet: jump close to it first
    final position = _scroll.position;
    final estimate = count <= 1 ? 0.0 : position.maxScrollExtent * index / (count - 1);
    _scroll.jumpTo(estimate.clamp(0.0, position.maxScrollExtent));
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(productId, index, count, retried: true));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PosCheckoutState>(posControllerProvider, _follow);
    final items = ref.watch(posControllerProvider.select((state) => state.cartItems));
    final isDark = context.isDarkMode;

    final ids = {for (final item in items) item.product.id};
    _rowKeys.removeWhere((id, _) => !ids.contains(id));

    return ListView.separated(
      controller: _scroll,
      padding: EdgeInsets.zero,
      itemCount: items.length,
      separatorBuilder: (_, __) => Divider(
        height: 1,
        thickness: 0.5,
        color: isDark ? AppColors.darkBorder : const Color(0xFFFDE68A),
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return KeyedSubtree(
          key: _rowKeys.putIfAbsent(item.product.id, () => GlobalKey()),
          child: CartItemRow(item: item, index: index),
        );
      },
    );
  }
}
