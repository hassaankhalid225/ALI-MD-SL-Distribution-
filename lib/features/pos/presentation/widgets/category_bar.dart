import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../product/presentation/controllers/category_controller.dart';

class CategoryBar extends ConsumerWidget {
  const CategoryBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);
    final selectedCatId = ref.watch(selectedCategoryProvider);
    final isDark = context.isDarkMode;

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final cat = isAll ? null : categories[index - 1];
          final catId = cat?.id;
          final isSelected = selectedCatId == catId;

          final label = isAll ? 'All' : cat!.name;

          Color bg;
          Color fg;
          BorderSide border = BorderSide.none;

          if (isSelected) {
            bg = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
            fg = isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary;
          } else {
            bg = isDark ? const Color(0xFF27272A) : const Color(0xFFFFEDD5);
            fg = isDark ? AppColors.darkTextPrimary : const Color(0xFF7C2D12);
            border = BorderSide(color: isDark ? AppColors.darkBorder : const Color(0xFFFDBA74), width: 1.0);
          }

          return InkWell(
            onTap: () {
              ref.read(selectedCategoryProvider.notifier).state = catId;
            },
            borderRadius: AppRadiiShadows.borderRadiusFull,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: AppRadiiShadows.borderRadiusFull,
                border: border != BorderSide.none ? Border.fromBorderSide(border) : null,
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: AppTypography.body(fg).copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
