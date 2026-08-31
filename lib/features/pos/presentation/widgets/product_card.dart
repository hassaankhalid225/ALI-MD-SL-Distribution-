import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../product/data/models/product_model.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';

class ProductCard extends ConsumerStatefulWidget {
  final DBProduct product;

  const ProductCard({super.key, required this.product});

  @override
  ConsumerState<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends ConsumerState<ProductCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final formattedPrice = CurrencyFormatter.format(
      widget.product.price,
      symbol: settings.currencySymbol,
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? 1.03 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeInOut,
        child: Material(
          color: cardBg,
          borderRadius: AppRadiiShadows.borderRadiusMd,
          elevation: _isHovered ? 2 : 0,
          child: InkWell(
            onTap: () {
              ref.read(posControllerProvider.notifier).addProductToCart(widget.product);
            },
            borderRadius: AppRadiiShadows.borderRadiusMd,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                borderRadius: AppRadiiShadows.borderRadiusMd,
                border: Border.all(color: border, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.product.category != null) ...[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: AppBadge(
                        label: widget.product.category!.name,
                        variant: AppBadgeVariant.outline,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Expanded(
                    child: Text(
                      widget.product.name,
                      style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.w600, fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formattedPrice,
                            style: AppTypography.mono(
                              isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
                          borderRadius: AppRadiiShadows.borderRadiusFull,
                        ),
                        child: const Icon(Icons.add, size: 15, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
