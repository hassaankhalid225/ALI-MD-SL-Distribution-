import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../data/models/category_model.dart';
import '../controllers/category_controller.dart';

class CategoryManagementScreen extends ConsumerWidget {
  const CategoryManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              Text('Category Management', style: AppTypography.heading(textPrimary).copyWith(fontSize: 20)),
              const SizedBox(height: 4),
              Text('Create and organize categories for POS filtering.', style: AppTypography.caption(textMuted)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: AppButton.primary(
                  label: 'Add Category',
                  icon: const Icon(Icons.add, size: 16),
                  fullWidth: true,
                  onPressed: () => _showCategoryDialog(context, ref),
                ),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Category Management', style: AppTypography.heading(textPrimary).copyWith(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text('Create and organize categories for POS quick filtering.', style: AppTypography.caption(textMuted)),
                    ],
                  ),
                  AppButton.primary(
                    label: 'Add Category',
                    icon: const Icon(Icons.add, size: 16),
                    onPressed: () => _showCategoryDialog(context, ref),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Divider(height: 1, color: border),
            const SizedBox(height: 16),

            Expanded(
              child: categories.isEmpty
                  ? const EmptyState(
                      title: 'No categories created',
                      message: 'Add a category to organize your products.',
                    )
                  : ListView.separated(
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        return Card(
                          child: ListTile(
                            title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(cat.description ?? 'No description'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 16),
                                  onPressed: () => _showCategoryDialog(context, ref, category: cat),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.destructive),
                                  onPressed: () => ref.read(categoryListProvider.notifier).deleteCategory(cat.id),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryDialog(BuildContext context, WidgetRef ref, {DBCategory? category}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CategoryFormDialog(category: category),
    );
  }
}

class _CategoryFormDialog extends ConsumerStatefulWidget {
  final DBCategory? category;

  const _CategoryFormDialog({this.category});

  @override
  ConsumerState<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends ConsumerState<_CategoryFormDialog> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.category != null) {
      _nameController.text = widget.category!.name;
      _descController.text = widget.category!.description ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Category name is required');
      return;
    }

    final notifier = ref.read(categoryListProvider.notifier);
    if (widget.category == null) {
      notifier.addCategory(name, description: _descController.text.trim());
    } else {
      notifier.updateCategory(widget.category!.id, name, description: _descController.text.trim());
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: widget.category == null ? 'Add Category' : 'Edit Category',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            label: 'Category Name *',
            controller: _nameController,
            errorText: _error,
            autofocus: true,
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Description (Optional)',
            controller: _descController,
          ),
        ],
      ),
      actions: [
        AppButton.ghost(label: 'Cancel', onPressed: () => Navigator.pop(context)),
        const SizedBox(width: 8),
        AppButton.primary(label: 'Save', onPressed: _save),
      ],
    );
  }
}
