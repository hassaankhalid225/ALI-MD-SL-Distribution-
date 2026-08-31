import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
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
    final posNotifier = ref.read(posControllerProvider.notifier);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final chipBg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;

    if (isMobile) {
      return _buildMobileLayout(
        context, posNotifier, settings, border, textPrimary, textMuted, chipBg, isDark,
      );
    }

    return _buildDesktopLayout(
      context, posNotifier, settings, border, textPrimary, textMuted, chipBg, isDark,
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    dynamic posNotifier,
    dynamic settings,
    Color border,
    Color textPrimary,
    Color textMuted,
    Color chipBg,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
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
                      style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.w600, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'SKU: ${item.product.sku ?? "N/A"}',
                      style: AppTypography.caption(textMuted).copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.format(item.subtotal, symbol: settings.currencySymbol),
                style: AppTypography.mono(textPrimary, fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 2),
              GestureDetector(
                onTap: () => posNotifier.removeProduct(item.product.id),
                child: const Icon(Icons.close, size: 16, color: AppColors.destructive),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              InkWell(
                onTap: () async {
                  final newPrice = await CalculatorDialog.show(
                    context,
                    title: 'Nuevo Precio: ${item.product.name}',
                    initialValue: item.overridePrice,
                    isInteger: false,
                  );
                  if (newPrice != null) {
                    posNotifier.updateProductPrice(item.product.id, newPrice);
                  }
                },
                borderRadius: AppRadiiShadows.borderRadiusMd,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: AppRadiiShadows.borderRadiusMd,
                    border: Border.all(color: border, width: 0.5),
                  ),
                  child: Text(
                    CurrencyFormatter.format(item.overridePrice, symbol: settings.currencySymbol),
                    style: AppTypography.mono(textPrimary, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () async {
                  final newQty = await CalculatorDialog.show(
                    context,
                    title: 'Cantidad: ${item.product.name}',
                    initialValue: item.quantity.toDouble(),
                    isInteger: true,
                  );
                  if (newQty != null) {
                    posNotifier.updateProductQuantity(item.product.id, newQty.toInt());
                  }
                },
                borderRadius: AppRadiiShadows.borderRadiusMd,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: AppRadiiShadows.borderRadiusMd,
                    border: Border.all(color: border, width: 0.5),
                  ),
                  child: Text(
                    'x${item.quantity}',
                    style: AppTypography.mono(
                      isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    dynamic posNotifier,
    dynamic settings,
    Color border,
    Color textPrimary,
    Color textMuted,
    Color chipBg,
    bool isDark,
  ) {
    // Yellow highlight background for the cart table rows
    final rowHighlight = const Color(0xFFFFF4C2);

    // Clickable cell for Price override -> instant numpad popup
    Widget priceCell = InkWell(
      onTap: () async {
        final newPrice = await CalculatorDialog.show(
          context,
          title: 'Modificar Precio: ${item.product.name}',
          initialValue: item.overridePrice,
          isInteger: false,
        );
        if (newPrice != null) {
          posNotifier.updateProductPrice(item.product.id, newPrice);
        }
      },
      borderRadius: AppRadiiShadows.borderRadiusMd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: rowHighlight,
          borderRadius: AppRadiiShadows.borderRadiusMd,
          border: Border.all(color: const Color(0xFFE6C200), width: 1.0),
        ),
        child: Text(
          CurrencyFormatter.format(item.overridePrice, symbol: settings.currencySymbol),
          textAlign: TextAlign.center,
          style: AppTypography.mono(textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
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
        if (newQty != null) {
          posNotifier.updateProductQuantity(item.product.id, newQty.toInt());
        }
      },
      borderRadius: AppRadiiShadows.borderRadiusMd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: rowHighlight,
          borderRadius: AppRadiiShadows.borderRadiusMd,
          border: Border.all(color: const Color(0xFFE6C200), width: 1.0),
        ),
        child: Text(
          'x${item.quantity}',
          textAlign: TextAlign.center,
          style: AppTypography.mono(
            isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'SKU: ${item.product.sku ?? "N/A"}',
                  style: AppTypography.caption(textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: priceCell),
          const SizedBox(width: 8),
          Expanded(flex: 1, child: qtyCell),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: Text(
              CurrencyFormatter.format(item.subtotal, symbol: settings.currencySymbol),
              textAlign: TextAlign.right,
              style: AppTypography.mono(textPrimary, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.destructive),
            onPressed: () => posNotifier.removeProduct(item.product.id),
            tooltip: 'Quitar articulo',
          ),
        ],
      ),
    );
  }
}
