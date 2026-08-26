import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii_shadows.dart';
import '../theme/app_typography.dart';
import '../extensions/build_context_extensions.dart';

enum AppBadgeVariant { defaultVariant, secondary, outline, destructive, warning }

class AppBadge extends StatelessWidget {
  final String label;
  final AppBadgeVariant variant;

  const AppBadge({
    super.key,
    required this.label,
    this.variant = AppBadgeVariant.defaultVariant,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    Color bg;
    Color fg;
    BorderSide border = BorderSide.none;

    switch (variant) {
      case AppBadgeVariant.defaultVariant:
        bg = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
        fg = isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary;
        break;
      case AppBadgeVariant.secondary:
        bg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
        fg = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        break;
      case AppBadgeVariant.outline:
        bg = Colors.transparent;
        fg = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        border = BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder);
        break;
      case AppBadgeVariant.destructive:
        bg = AppColors.destructive.withValues(alpha: 0.15);
        fg = AppColors.destructive;
        break;
      case AppBadgeVariant.warning:
        bg = AppColors.warning.withValues(alpha: 0.15);
        fg = AppColors.warning;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadiiShadows.borderRadiusFull,
        border: border != BorderSide.none ? Border.fromBorderSide(border) : null,
      ),
      child: Text(
        label,
        style: AppTypography.caption(fg).copyWith(fontWeight: FontWeight.w500, fontSize: 11),
      ),
    );
  }
}
