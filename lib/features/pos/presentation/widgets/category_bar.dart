import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../product/presentation/controllers/category_controller.dart';
import '../../../product/presentation/widgets/sort_order_dialogs.dart';

class CategoryBar extends ConsumerWidget {
  const CategoryBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);
    final selectedCatId = ref.watch(selectedCategoryProvider);
    final isDark = context.isDarkMode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _buildCategoryChip(
            label: ref.tr('all'),
            isSelected: selectedCatId == null,
            isDark: isDark,
            onTap: () {
              ref.read(selectedCategoryProvider.notifier).state = null;
            },
          ),
          ...categories.map((cat) {
            final isSelected = selectedCatId == cat.id;
            return _buildCategoryChip(
              label: cat.name,
              isSelected: isSelected,
              isDark: isDark,
              onTap: () {
                ref.read(selectedCategoryProvider.notifier).state = cat.id;
              },
            );
          }),
          // The shop sets the order of the categories and products itself
          const SortOrderMenuButton(compact: true),
        ],
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    Color bg;
    Color fg;
    BorderSide border = BorderSide.none;

    if (isSelected) {
      bg = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
      fg = isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary;
    } else {
      bg = isDark ? const Color(0xFF27272A) : const Color(0xFFFFEDD5);
      fg = isDark ? AppColors.darkTextPrimary : const Color(0xFF7C2D12);
      border = BorderSide(
        color: isDark ? AppColors.darkBorder : const Color(0xFFFDBA74),
        width: 1.0,
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadiiShadows.borderRadiusFull,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadiiShadows.borderRadiusFull,
          border: border != BorderSide.none ? Border.fromBorderSide(border) : null,
        ),
        child: Text(
          label,
          style: AppTypography.body(fg).copyWith(
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}
