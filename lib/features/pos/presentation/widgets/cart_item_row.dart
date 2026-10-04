import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/calculator_dialog.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/cart_item.dart';
import '../controllers/pos_controller.dart';

class CartItemRow extends ConsumerWidget {
  final CartItem item;
  final int index;

  const CartItemRow({
    super.key,
    required this.item,
    this.index = 0,
  });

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
    final isDark = context.isDarkMode;
    final currency = settings.currencySymbol;
    return InkWell(
      onTap: () => posNotifier.selectCartItem(item.product.id),
      child: Container(
        color: isSelected ? (isDark ? const Color(0xFF27272A) : const Color(0xFFFEF08A)) : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text(
                '${index + 1}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF78350F)),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${CurrencyFormatter.format(item.overridePrice, symbol: currency)} × ${item.quantity}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF78350F), fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Text(
              CurrencyFormatter.format(item.subtotal, symbol: currency),
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: () {
                final removed = posNotifier.removeProduct(item.product.id);
                if (context.mounted) {
                  AppFeedback.showInfo(
                    context,
                    '${item.product.name} eliminado',
                    actionLabel: 'Deshacer',
                    onAction: () {
                      if (removed != null) {
                        for (int i = 0; i < removed.quantity; i++) {
                          posNotifier.addProductToCart(removed.product);
                        }
                      }
                    },
                  );
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(4.0),
                child: Icon(Icons.close, size: 16, color: Color(0xFFDC2626)),
              ),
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
    final currency = settings.currencySymbol;

    // Clickable cell for Price override -> instant numpad popup
    Widget priceCell = InkWell(
      onTap: () async {
        final newPrice = await CalculatorDialog.show(
          context,
          title: 'Modificar Precio: ${item.product.name}',
          initialValue: item.overridePrice,
          isInteger: false,
        );
        if (newPrice != null && context.mounted) {
          final res = posNotifier.updateProductPrice(item.product.id, newPrice);
          if (res.success) {
            AppFeedback.showSuccess(context, res.message);
          } else {
            AppFeedback.showError(context, res.message);
          }
        }
      },
      borderRadius: BorderRadius.circular(3),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: const Color(0xFFB45309), width: 0.8),
        ),
        child: Text(
          CurrencyFormatter.format(item.overridePrice, symbol: currency),
          textAlign: TextAlign.right,
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 11.5,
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
          title: 'Ajustar Cantidad: ${item.product.name}',
          initialValue: item.quantity.toDouble(),
          isInteger: true,
        );
        if (newQty != null && context.mounted) {
          final res = posNotifier.updateProductQuantity(item.product.id, newQty.toInt());
          if (res.success) {
            AppFeedback.showSuccess(context, res.message);
          } else {
            AppFeedback.showError(context, res.message);
          }
        }
      },
      borderRadius: BorderRadius.circular(3),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: const Color(0xFFB45309), width: 0.8),
        ),
        child: Text(
          '${item.quantity}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF1E3A8A),
            fontSize: 12,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );

    final isDark = context.isDarkMode;
    final isEven = index % 2 == 0;
    final rowBg = isSelected
        ? (isDark ? const Color(0xFF27272A) : const Color(0xFFFEF08A))
        : (isEven ? Colors.transparent : (isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFFDE68A).withValues(alpha: 0.25)));

    Widget rowContent = Container(
      color: rowBg,
      padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 6),
      child: Row(
        children: [
          // Row index number (1, 2, 3...)
          SizedBox(
            width: 22,
            child: Row(
              children: [
                if (isSelected)
                  Container(
                    width: 3,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E3A8A),
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
                Expanded(
                  child: Text(
                    '${index + 1}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? const Color(0xFF1E3A8A) : const Color(0xFF78350F),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),

          // Product Name (Single line, compact, bold)
          Expanded(
            child: Text(
              item.product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Price cell
          SizedBox(width: 64, child: priceCell),
          const SizedBox(width: 4),

          // Qty cell
          SizedBox(width: 42, child: qtyCell),
          const SizedBox(width: 4),

          // Subtotal
          SizedBox(
            width: 66,
            child: Text(
              CurrencyFormatter.format(item.subtotal, symbol: currency),
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(width: 4),

          InkWell(
            onTap: () {
              final removed = posNotifier.removeProduct(item.product.id);
              if (context.mounted) {
                AppFeedback.showInfo(
                  context,
                  '${item.product.name} eliminado del ticket',
                  actionLabel: 'Deshacer',
                  onAction: () {
                    if (removed != null) {
                      for (int i = 0; i < removed.quantity; i++) {
                        posNotifier.addProductToCart(removed.product);
                      }
                    }
                  },
                );
              }
            },
            borderRadius: BorderRadius.circular(3),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2.0, vertical: 2.0),
              child: Icon(Icons.close, size: 15, color: Color(0xFFDC2626)),
            ),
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
