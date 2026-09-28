import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii_shadows.dart';
import '../theme/app_typography.dart';
import '../extensions/build_context_extensions.dart';

enum AppButtonVariant { primary, outline, ghost, destructive, warning, icon }

class AppButton extends StatelessWidget {
  final String? label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;
  final EdgeInsetsGeometry? padding;
  final double? fontSize;

  const AppButton({
    super.key,
    this.label,
    this.icon,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = false,
    this.padding,
    this.fontSize,
  });

  const AppButton.primary({
    super.key,
    required String this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.fullWidth = false,
    this.padding,
    this.fontSize,
  }) : variant = AppButtonVariant.primary;

  const AppButton.outline({
    super.key,
    required String this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.fullWidth = false,
    this.padding,
    this.fontSize,
  }) : variant = AppButtonVariant.outline;

  const AppButton.ghost({
    super.key,
    required String this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.fullWidth = false,
    this.padding,
    this.fontSize,
  }) : variant = AppButtonVariant.ghost;

  const AppButton.destructive({
    super.key,
    required String this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.fullWidth = false,
    this.padding,
    this.fontSize,
  }) : variant = AppButtonVariant.destructive;

  const AppButton.warning({
    super.key,
    required String this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.fullWidth = false,
    this.padding,
    this.fontSize,
  }) : variant = AppButtonVariant.warning;

  const AppButton.icon({
    super.key,
    required Widget this.icon,
    this.onPressed,
    this.isLoading = false,
    this.padding,
  })  : label = null,
        fullWidth = false,
        fontSize = null,
        variant = AppButtonVariant.icon;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    Color bg;
    Color fg;
    BorderSide border = BorderSide.none;

    switch (variant) {
      case AppButtonVariant.primary:
        bg = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
        fg = isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary;
        break;
      case AppButtonVariant.outline:
        bg = Colors.transparent;
        fg = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        border = BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.0,
        );
        break;
      case AppButtonVariant.ghost:
        bg = Colors.transparent;
        fg = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        break;
      case AppButtonVariant.destructive:
        bg = AppColors.destructive;
        fg = Colors.white;
        break;
      case AppButtonVariant.warning:
        bg = const Color(0xFFF59E0B);
        fg = Colors.white;
        break;
      case AppButtonVariant.icon:
        bg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
        fg = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        break;
    }

    Widget content;
    if (isLoading) {
      content = SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(fg),
        ),
      );
    } else {
      final children = <Widget>[];
      if (icon != null) {
        children.add(icon!);
      }
      if (label != null) {
        if (icon != null) children.add(const SizedBox(width: 6));
        children.add(
          Flexible(
            child: Text(
              label!,
              style: AppTypography.body(fg).copyWith(
                fontWeight: FontWeight.w600,
                fontSize: fontSize,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        );
      }
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      );
    }

    if (variant == AppButtonVariant.icon) {
      return InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: AppRadiiShadows.borderRadiusMd,
        child: Container(
          padding: padding ?? const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadiiShadows.borderRadiusMd,
            border: border != BorderSide.none ? Border.fromBorderSide(border) : null,
          ),
          child: content,
        ),
      );
    }

    final button = Material(
      color: bg,
      borderRadius: AppRadiiShadows.borderRadiusMd,
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: AppRadiiShadows.borderRadiusMd,
        child: Container(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: AppRadiiShadows.borderRadiusMd,
            border: border != BorderSide.none ? Border.fromBorderSide(border) : null,
          ),
          child: Center(
            widthFactor: fullWidth ? null : 1.0,
            child: content,
          ),
        ),
      ),
    );

    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}
