import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/calculator_dialog.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/cart_item.dart';
import '../controllers/pos_controller.dart';

class CartItemRow extends ConsumerWidget {
  final CartItem item;

  const CartItemRow({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final posState = ref.watch(posControllerProvider);
    final posNotifier = ref.read(posControllerProvider.notifier);
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final isSelected = posState.selectedCartItemId == item.product.id ||
        (posState.selectedCartItemId == null &&
            posState.cartItems.isNotEmpty &&
            posState.cartItems.last.product.id == item.product.id);

    if (isMobile) {
      return _buildMobileLayout(
        context,
        posNotifier,
        settings,
        isSelected,
      );
    }

    return _buildDesktopLayout(
      context,
      posNotifier,
      settings,
      isSelected,
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    dynamic posNotifier,
    dynamic settings,
    bool isSelected,
  ) {
    return InkWell(
      onTap: () => posNotifier.selectCartItem(item.product.id),
      child: Container(
        color: isSelected ? const Color(0xFFFFF8CC) : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.name,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.product.sku != null && item.product.sku!.isNotEmpty)
                        Text(
                          'SKU: ${item.product.sku}',
                          style: const TextStyle(
                            color: Color(0xFF4B5563),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  CurrencyFormatter.format(item.subtotal, symbol: settings.currencySymbol),
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => posNotifier.removeProduct(item.product.id),
                  child: const Icon(Icons.close, size: 18, color: Color(0xFFDC2626)),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                InkWell(
                  onTap: () async {
                    final newPrice = await CalculatorDialog.show(
                      context,
                      title: 'New Price: ${item.product.name}',
                      initialValue: item.overridePrice,
                      isInteger: false,
                    );
                    if (newPrice != null) {
                      posNotifier.updateProductPrice(item.product.id, newPrice);
                    }
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFB45309), width: 1.0),
                    ),
                    child: Text(
                      CurrencyFormatter.format(item.overridePrice, symbol: settings.currencySymbol),
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () async {
                    final newQty = await CalculatorDialog.show(
                      context,
                      title: 'Quantity: ${item.product.name}',
                      initialValue: item.quantity.toDouble(),
                      isInteger: true,
                    );
                    if (newQty != null) {
                      posNotifier.updateProductQuantity(item.product.id, newQty.toInt());
                    }
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFB45309), width: 1.0),
                    ),
                    child: Text(
                      'x${item.quantity}',
                      style: const TextStyle(
                        color: Color(0xFF1E3A8A),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    dynamic posNotifier,
    dynamic settings,
    bool isSelected,
  ) {
    // Clickable cell for Price override -> instant numpad popup
    Widget priceCell = InkWell(
      onTap: () async {
        final newPrice = await CalculatorDialog.show(
          context,
          title: 'Modify Price: ${item.product.name}',
          initialValue: item.overridePrice,
          isInteger: false,
        );
        if (newPrice != null) {
          posNotifier.updateProductPrice(item.product.id, newPrice);
        }
      },
      borderRadius: BorderRadius.circular(5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFFB45309), width: 1.1),
        ),
        child: Text(
          CurrencyFormatter.format(item.overridePrice, symbol: settings.currencySymbol),
          textAlign: TextAlign.right,
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );

    // Clickable cell for Quantity override -> instant numpad popup
    Widget qtyCell = InkWell(
      onTap: () async {
        final newQty = await CalculatorDialog.show(
          context,
          title: 'Adjust Quantity: ${item.product.name}',
          initialValue: item.quantity.toDouble(),
          isInteger: true,
        );
        if (newQty != null) {
          posNotifier.updateProductQuantity(item.product.id, newQty.toInt());
        }
      },
      borderRadius: BorderRadius.circular(5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFFB45309), width: 1.1),
        ),
        child: Text(
          'x${item.quantity}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF1E3A8A),
            fontSize: 14,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );

    Widget rowContent = Container(
      color: isSelected ? const Color(0xFFFFF8CC) : Colors.transparent,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      child: Row(
        children: [
          // Blue selection marker space
          Container(
            width: 3.5,
            height: 32,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF1E3A8A) : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.product.name,
                  style: const TextStyle(
                    color: Color(0xFF111827), // high-contrast dark black
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.product.sku != null && item.product.sku!.isNotEmpty)
                  Text(
                    'SKU: ${item.product.sku}',
                    style: const TextStyle(
                      color: Color(0xFF4B5563),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: priceCell),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: qtyCell),
          const SizedBox(width: 8),
          SizedBox(
            width: 76,
            child: Text(
              CurrencyFormatter.format(item.subtotal, symbol: settings.currencySymbol),
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 15,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20, color: Color(0xFFDC2626)),
            onPressed: () => posNotifier.removeProduct(item.product.id),
            tooltip: 'Remove item',
          ),
        ],
      ),
    );

    return InkWell(
      onTap: () => posNotifier.selectCartItem(item.product.id),
      child: rowContent,
    );
  }
}
