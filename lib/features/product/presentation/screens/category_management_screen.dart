import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/no_internet_dialog.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../data/models/category_model.dart';
import '../controllers/category_controller.dart';
import '../controllers/product_controller.dart';
import '../widgets/sort_order_dialogs.dart';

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
              Row(
                children: [
                  const AppReloadButton(),
                  const SizedBox(width: 8),
                  AppButton.outline(
                    label: 'Ordenar',
                    icon: const Icon(Icons.swap_vert, size: 16),
                    onPressed: () => showCategoryOrderDialog(context, ref),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton.primary(
                      label: 'Add Category',
                      icon: const Icon(Icons.add, size: 16),
                      fullWidth: true,
                      onPressed: () => _showCategoryDialog(context, ref),
                    ),
                  ),
                ],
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
                  Row(
                    children: [
                      const AppReloadButton(),
                      const SizedBox(width: 10),
                      AppButton.outline(
                        label: 'Ordenar categorías',
                        icon: const Icon(Icons.swap_vert, size: 16),
                        onPressed: () => showCategoryOrderDialog(context, ref),
                      ),
                      const SizedBox(width: 10),
                      AppButton.primary(
                        label: 'Add Category',
                        icon: const Icon(Icons.add, size: 16),
                        onPressed: () => _showCategoryDialog(context, ref),
                      ),
                    ],
                  ),
                ],
              ),
            ],
            // Top Metric Bar matching the Spanish POS info strip
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDBA74), width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.label_outlined, size: 16, color: Color(0xFF9A3412)),
                      const SizedBox(width: 6),
                      Text(
                        'Total Categories: ${categories.length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFF6CA38), width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 16, color: Color(0xFF92400E)),
                      const SizedBox(width: 6),
                      Text(
                        'Total Products: ${ref.watch(productCatalogProvider).length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: border),
            const SizedBox(height: 14),

            Expanded(
              child: categories.isEmpty
                  ? const EmptyState(
                      title: 'No categories created',
                      message: 'Add a category to organize your products.',
                    )
                  : isMobile
                      ? ListView.separated(
                          itemCount: categories.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final prodCount = ref.watch(productCatalogProvider).where((p) => p.category?.id == cat.id).length;
                            return Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEDD5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFFDBA74), width: 1.2),
                              ),
                              child: ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFFDBA74)),
                                  ),
                                  child: const Icon(Icons.label_rounded, size: 20, color: Color(0xFFC2410C)),
                                ),
                                title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7C2D12), fontSize: 14.5)),
                                subtitle: Text(
                                  '$prodCount products ${cat.description != null && cat.description!.isNotEmpty ? "· ${cat.description}" : ""}',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF9A3412)),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF7C2D12)),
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
                        )
                      : GridView.builder(
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 280,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            mainAxisExtent: 110,
                          ),
                          itemCount: categories.length,
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final prodCount = ref.watch(productCatalogProvider).where((p) => p.category?.id == cat.id).length;
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEDD5), // Warm peach from POS reference photo
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFFDBA74), width: 1.4),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFDBA74).withValues(alpha: 0.25),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Icon(Icons.label_rounded, size: 16, color: Color(0xFFC2410C)),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          cat.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF7C2D12),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFEF3C7),
                                          borderRadius: BorderRadius.circular(5),
                                          border: Border.all(color: const Color(0xFFF6CA38)),
                                        ),
                                        child: Text(
                                          '$prodCount Products',
                                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF7C2D12)),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _showCategoryDialog(context, ref, category: cat),
                                          ),
                                          const SizedBox(width: 10),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.destructive),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () => _confirmDelete(context, ref, cat, prodCount),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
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

  void _confirmDelete(BuildContext context, WidgetRef ref, DBCategory category, int prodCount) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => AppBottomSheet(
        title: 'Eliminar Categoría',
        content: Text(
          prodCount > 0
              ? 'La categoría "${category.name}" tiene $prodCount productos asociados. ¿Está seguro de que desea eliminarla?'
              : '¿Está seguro de que desea eliminar la categoría "${category.name}"?',
        ),
        actions: [
          AppButton.ghost(label: 'Cancelar', onPressed: () => Navigator.pop(context)),
          const SizedBox(width: 8),
          AppButton.destructive(
            label: 'Eliminar',
            onPressed: () async {
              if (!await NoInternetDialog.ensureOnline(context, ref)) return;
              try {
                await ref.read(categoryListProvider.notifier).deleteCategory(category.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  AppFeedback.showInfo(context, 'Categoría "${category.name}" eliminada.');
                }
              } catch (e) {
                if (context.mounted) {
                  AppFeedback.showError(context, 'Error al eliminar categoría: $e');
                }
              }
            },
          ),
        ],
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

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'El nombre de la categoría es obligatorio');
      return;
    }

    if (!await NoInternetDialog.ensureOnline(context, ref)) return;

    try {
      final notifier = ref.read(categoryListProvider.notifier);
      if (widget.category == null) {
        await notifier.addCategory(name, description: _descController.text.trim());
        if (mounted) {
          Navigator.pop(context);
          AppFeedback.showSuccess(context, '✓ Categoría "$name" creada.');
        }
      } else {
        await notifier.updateCategory(widget.category!.id, name, description: _descController.text.trim());
        if (mounted) {
          Navigator.pop(context);
          AppFeedback.showSuccess(context, '✓ Categoría "$name" actualizada.');
        }
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error al guardar categoría: $e');
      }
    }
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
