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

  void _onTap() {
    // Add straight away; the press animation plays on its own afterwards
    final res = ref.read(posControllerProvider.notifier).addProductToCart(widget.product);
    _animController.forward().then((_) {
      if (mounted) _animController.reverse();
    });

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
    // Only this product's quantity: the tile rebuilds when it changes, not on every cart change
    final inCartQty = ref.watch(posControllerProvider.select((state) {
      for (final item in state.cartItems) {
        if (item.product.id == widget.product.id) return item.quantity;
      }
      return 0;
    }));
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final formattedPrice = CurrencyFormatter.format(
      widget.product.price,
      symbol: settings.currencySymbol,
    );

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
            color: inCartQty > 0
                ? (isDark ? const Color(0xFF26200A) : const Color(0xFFFEF9C3).withValues(alpha: 0.45))
                : cardBg,
            borderRadius: AppRadiiShadows.borderRadiusMd,
            elevation: _isHovered ? 2 : 0,
            child: InkWell(
              onTap: _onTap,
              borderRadius: AppRadiiShadows.borderRadiusMd,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: AppRadiiShadows.borderRadiusMd,
                  border: Border.all(
                    color: inCartQty > 0
                        ? (isDark ? Colors.amber.withValues(alpha: 0.45) : const Color(0xFFF59E0B).withValues(alpha: 0.45))
                        : border,
                    width: inCartQty > 0 ? 1.4 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          widget.product.name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: inCartQty > 0 ? FontWeight.bold : FontWeight.w600,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            height: 1.2,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          formattedPrice,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace',
                            color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A),
                          ),
                        ),
                        if (widget.product.quantity <= 0) ...[
                          const SizedBox(width: 4),
                          const Text(
                            '(Agotado)',
                            style: TextStyle(
                              fontSize: 9,
                              color: Color(0xFFEF4444),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
