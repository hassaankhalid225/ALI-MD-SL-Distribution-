import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../product/data/models/product_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';

import '../../../../core/widgets/app_feedback.dart';
import '../../data/models/cart_item.dart';

class ProductCard extends ConsumerStatefulWidget {
  final DBProduct product;

  const ProductCard({super.key, required this.product});

  @override
  ConsumerState<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends ConsumerState<ProductCard> with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.94).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onTap() async {
    await _animController.forward();
    await _animController.reverse();

    if (!mounted) return;
    final res = ref.read(posControllerProvider.notifier).addProductToCart(widget.product);

    if (mounted && !res.success) {
      AppFeedback.showError(
        context,
        res.message,
        duration: const Duration(milliseconds: 3000),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final posState = ref.watch(posControllerProvider);
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final formattedPrice = CurrencyFormatter.format(
      widget.product.price,
      symbol: settings.currencySymbol,
    );

    // Check if this product is already in the active ticket
    final cartItem = posState.cartItems.cast<CartItem?>().firstWhere(
      (item) => item?.product.id == widget.product.id,
      orElse: () => null,
    );
    final inCartQty = cartItem?.quantity ?? 0;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedScale(
          scale: _isHovered ? 1.03 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeInOut,
          child: Material(
            color: cardBg,
            borderRadius: AppRadiiShadows.borderRadiusMd,
            elevation: _isHovered ? 2 : 0,
            child: InkWell(
              onTap: _onTap,
              borderRadius: AppRadiiShadows.borderRadiusMd,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: AppRadiiShadows.borderRadiusMd,
                  border: Border.all(
                    color: inCartQty > 0
                        ? (isDark ? Colors.amber : const Color(0xFFF59E0B))
                        : border,
                    width: inCartQty > 0 ? 1.4 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (widget.product.category != null)
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: (isDark ? AppColors.darkPrimary : const Color(0xFF2563EB)).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  widget.product.category!.name,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.normal,
                                    color: isDark ? AppColors.darkPrimary : const Color(0xFF1D4ED8),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        if (inCartQty > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.shopping_cart, size: 10, color: Colors.white),
                                const SizedBox(width: 2),
                                Text(
                                  'x$inCartQty',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        widget.product.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: inCartQty > 0 ? FontWeight.w600 : FontWeight.normal,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                          height: 1.25,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formattedPrice,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace',
                            color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A),
                          ),
                        ),
                        if (widget.product.quantity <= 0)
                          const Text(
                            'Sin stock',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: Color(0xFFEF4444),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
