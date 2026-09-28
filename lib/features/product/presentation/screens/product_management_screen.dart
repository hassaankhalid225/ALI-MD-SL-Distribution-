import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/no_internet_dialog.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../controllers/category_controller.dart';
import '../controllers/product_controller.dart';

class ProductManagementScreen extends ConsumerWidget {
  const ProductManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productCatalogProvider);
    final settings = ref.watch(settingsProvider);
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
              Text('Product Catalog', style: AppTypography.heading(textPrimary).copyWith(fontSize: 20)),
              const SizedBox(height: 4),
              Text('Manage product prices, SKUs, and categories.', style: AppTypography.caption(textMuted)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const AppReloadButton(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton.primary(
                      label: 'Add Product',
                      icon: const Icon(Icons.add, size: 16),
                      fullWidth: true,
                      onPressed: () => _showProductDialog(context, ref),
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
                      Text('Product Catalog', style: AppTypography.heading(textPrimary).copyWith(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text('Manage product prices, SKUs, and category associations.', style: AppTypography.caption(textMuted)),
                    ],
                  ),
                  Row(
                    children: [
                      const AppReloadButton(),
                      const SizedBox(width: 10),
                      AppButton.primary(
                        label: 'Add Product',
                        icon: const Icon(Icons.add, size: 16),
                        onPressed: () => _showProductDialog(context, ref),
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
                        'Total Products: ${products.length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                      ),
                    ],
                  ),
                ),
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
                        'Categories: ${ref.watch(categoryListProvider).length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF4ADE80)),
                      const SizedBox(width: 6),
                      Text(
                        'In Stock: ${products.where((p) => p.quantity > 0).length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCA5A5), width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFF991B1B)),
                      const SizedBox(width: 6),
                      Text(
                        'Negative / Low: ${products.where((p) => p.quantity <= 0).length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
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
              child: products.isEmpty
                  ? const EmptyState(
                      title: 'No products in catalog',
                      message: 'Click "Add Product" above to create your first catalog product.',
                    )
                  : isMobile
                      ? ListView.separated(
                          itemCount: products.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                    final prod = products[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            // Spanish POS Yellow Accent Bar
                            Container(
                              width: 5,
                              color: const Color(0xFFF6CA38),
                            ),
                            Expanded(
                              child: ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFF6CA38).withValues(alpha: 0.5)),
                                  ),
                                  child: const Icon(Icons.inventory_2_outlined, size: 20, color: Color(0xFF92400E)),
                                ),
                                title: Text(prod.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFEDD5),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: const Color(0xFFFDBA74), width: 0.8),
                                      ),
                                      child: Text(
                                        prod.category?.name ?? 'Uncategorized',
                                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                                      ),
                                    ),
                                     Builder(
                                       builder: (context) {
                                         final isPos = prod.quantity > 0;
                                         final isNeg = prod.quantity < 0;
                                         return Container(
                                           padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                           decoration: BoxDecoration(
                                             color: isPos
                                                 ? const Color(0xFFDCFCE7)
                                                 : (isNeg ? const Color(0xFFFEE2E2) : const Color(0xFFF1F5F9)),
                                             borderRadius: BorderRadius.circular(4),
                                             border: Border.all(
                                               color: isPos
                                                   ? const Color(0xFF86EFAC)
                                                   : (isNeg ? const Color(0xFFFCA5A5) : const Color(0xFFCBD5E1)),
                                               width: 0.8,
                                             ),
                                           ),
                                           child: Text(
                                             'Stock: ${prod.quantity}',
                                             style: TextStyle(
                                               fontSize: 10.5,
                                               fontWeight: FontWeight.bold,
                                               color: isPos
                                                   ? const Color(0xFF15803D)
                                                   : (isNeg ? const Color(0xFFB91C1C) : const Color(0xFF64748B)),
                                             ),
                                           ),
                                         );
                                       },
                                     ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: const Color(0xFFBFDBFE)),
                                      ),
                                      child: Text(
                                        CurrencyFormatter.format(prod.price, symbol: settings.currencySymbol),
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 16),
                                      onPressed: () => _showProductDialog(context, ref, product: prod),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.destructive),
                                      onPressed: () => _confirmDelete(context, ref, prod),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                          },
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkCard : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: SingleChildScrollView(
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFF334155)),
                              headingTextStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              columnSpacing: 24,
                              columns: const [
                                DataColumn(label: Text('#')),
                                DataColumn(label: Text('Product Name')),
                                DataColumn(label: Text('Company')),
                                DataColumn(label: Text('Category')),
                                DataColumn(label: Text('Purchase')),
                                DataColumn(label: Text('Sale')),
                                DataColumn(label: Text('Stock')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: products.asMap().entries.map((entry) {
                                final idx = entry.key + 1;
                                final prod = entry.value;
                                return DataRow(
                                  cells: [
                                    DataCell(Text('$idx', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B)))),
                                    DataCell(Text(prod.name, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0F172A)))),
                                    DataCell(Text(prod.company ?? 'N/A')),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFEDD5),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: const Color(0xFFFDBA74), width: 1.0),
                                        ),
                                        child: Text(
                                          prod.category?.name ?? 'Uncategorized',
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                                        ),
                                      ),
                                    ),
                                    DataCell(Text(CurrencyFormatter.format(prod.purchasePrice, symbol: settings.currencySymbol))),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEFF6FF),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: const Color(0xFFBFDBFE)),
                                        ),
                                        child: Text(
                                          CurrencyFormatter.format(prod.price, symbol: settings.currencySymbol),
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                                        ),
                                      ),
                                    ),
                                     DataCell(
                                       Builder(
                                         builder: (context) {
                                           final isPos = prod.quantity > 0;
                                           final isNeg = prod.quantity < 0;
                                           return Container(
                                             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                             decoration: BoxDecoration(
                                               color: isPos
                                                   ? const Color(0xFFDCFCE7)
                                                   : (isNeg ? const Color(0xFFFEE2E2) : const Color(0xFFF1F5F9)),
                                               borderRadius: BorderRadius.circular(6),
                                               border: Border.all(
                                                 color: isPos
                                                     ? const Color(0xFF86EFAC)
                                                     : (isNeg ? const Color(0xFFFCA5A5) : const Color(0xFFCBD5E1)),
                                                 width: 1.0,
                                               ),
                                             ),
                                             child: Text(
                                               '${prod.quantity}',
                                               style: TextStyle(
                                                 fontWeight: FontWeight.bold,
                                                 color: isPos
                                                     ? const Color(0xFF15803D)
                                                     : (isNeg ? const Color(0xFFB91C1C) : const Color(0xFF64748B)),
                                               ),
                                             ),
                                           );
                                         },
                                       ),
                                     ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit_outlined, size: 16),
                                            onPressed: () => _showProductDialog(context, ref, product: prod),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.destructive),
                                            onPressed: () => _confirmDelete(context, ref, prod),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProductDialog(BuildContext context, WidgetRef ref, {DBProduct? product}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProductFormDialog(product: product),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, DBProduct product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => AppBottomSheet(
        title: 'Delete Product',
        content: Text('Are you sure you want to delete "${product.name}"?'),
        actions: [
          AppButton.ghost(label: 'Cancel', onPressed: () => Navigator.pop(context)),
          const SizedBox(width: 8),
          AppButton.destructive(
            label: 'Delete',
            onPressed: () async {
              if (!await NoInternetDialog.ensureOnline(context, ref)) return;
              try {
                await ref.read(productCatalogProvider.notifier).deleteProduct(product.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  AppFeedback.showInfo(context, 'Producto "${product.name}" eliminado correctamente.');
                }
              } catch (e) {
                if (context.mounted) {
                  AppFeedback.showError(context, 'Error al eliminar producto: $e');
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ProductFormDialog extends ConsumerStatefulWidget {
  final DBProduct? product;

  const _ProductFormDialog({this.product});

  @override
  ConsumerState<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<_ProductFormDialog> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _skuController = TextEditingController();
  final _companyController = TextEditingController();
  final _quantityController = TextEditingController();
  DBCategory? _selectedCategory;
  String? _nameError;
  String? _priceError;

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _nameController.text = widget.product!.name;
      _priceController.text = widget.product!.price.toString();
      _purchasePriceController.text = widget.product!.purchasePrice.toString();
      _skuController.text = widget.product!.sku ?? '';
      _companyController.text = widget.product!.company ?? '';
      _quantityController.text = widget.product!.quantity.toString();
      _selectedCategory = widget.product!.category;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _purchasePriceController.dispose();
    _skuController.dispose();
    _companyController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _nameError = null;
      _priceError = null;
    });

    final name = _nameController.text.trim();
    final priceStr = _priceController.text.trim();
    final price = double.tryParse(priceStr);
    final purchasePrice = double.tryParse(_purchasePriceController.text.trim()) ?? 0.0;
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 0;

    bool hasError = false;
    if (name.isEmpty) {
      _nameError = 'Product name is required';
      hasError = true;
    }
    if (price == null || price < 0) {
      _priceError = 'Valid non-negative price is required';
      hasError = true;
    }

    if (hasError) return;
    if (!await NoInternetDialog.ensureOnline(context, ref)) return;

    try {
      final notifier = ref.read(productCatalogProvider.notifier);
      final sku = _skuController.text.trim().isEmpty ? null : _skuController.text.trim();
      final company = _companyController.text.trim().isEmpty ? null : _companyController.text.trim();

      if (widget.product == null) {
        await notifier.addProduct(
          name: name,
          price: price!,
          purchasePrice: purchasePrice,
          sku: sku,
          company: company,
          category: _selectedCategory,
          quantity: quantity,
        );
        if (mounted) {
          Navigator.of(context).pop();
          AppFeedback.showSuccess(context, '✓ Producto "$name" añadido al catálogo.');
        }
      } else {
        await notifier.updateProduct(
          id: widget.product!.id,
          name: name,
          price: price!,
          purchasePrice: purchasePrice,
          sku: sku,
          company: company,
          category: _selectedCategory,
          quantity: quantity,
        );
        if (mounted) {
          Navigator.of(context).pop();
          AppFeedback.showSuccess(context, '✓ Producto "$name" actualizado correctamente.');
        }
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Error al guardar producto: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoryListProvider);

    return AppBottomSheet(
      title: widget.product == null ? 'Add New Product' : 'Edit Product',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'Product Name *',
            controller: _nameController,
            errorText: _nameError,
            autofocus: true,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<DBCategory>(
            initialValue: categories.any((c) => c.id == _selectedCategory?.id)
                ? categories.firstWhere((c) => c.id == _selectedCategory?.id)
                : null,
            decoration: const InputDecoration(labelText: 'Category'),
            items: categories.map((cat) {
              return DropdownMenuItem<DBCategory>(
                value: cat,
                child: Text(cat.name),
              );
            }).toList(),
            onChanged: (cat) => setState(() => _selectedCategory = cat),
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Company / Brand',
            hintText: 'e.g. Nestle, Unilever',
            controller: _companyController,
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'SKU Code (Optional)',
            controller: _skuController,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Purchase Price',
                  controller: _purchasePriceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  label: 'Sale Price *',
                  controller: _priceController,
                  errorText: _priceError,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Stock Quantity',
            hintText: 'e.g. 100, 0, or -5',
            controller: _quantityController,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
          ),
        ],
      ),
      actions: [
        AppButton.ghost(label: 'Cancel', onPressed: () => Navigator.pop(context)),
        const SizedBox(width: 8),
        AppButton.primary(label: 'Save Product', onPressed: _save),
      ],
    );
  }
}
