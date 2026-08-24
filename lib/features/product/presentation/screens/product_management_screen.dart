import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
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
              SizedBox(
                width: double.infinity,
                child: AppButton.primary(
                  label: 'Add Product',
                  icon: const Icon(Icons.add, size: 16),
                  fullWidth: true,
                  onPressed: () => _showProductDialog(context, ref),
                ),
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
                  AppButton.primary(
                    label: 'Add Product',
                    icon: const Icon(Icons.add, size: 16),
                    onPressed: () => _showProductDialog(context, ref),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Divider(height: 1, color: border),
            const SizedBox(height: 16),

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
                    return Card(
                      child: ListTile(
                        title: Text(prod.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${prod.category?.name ?? "Uncategorized"}${prod.company != null ? " · ${prod.company}" : ""}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(CurrencyFormatter.format(prod.price, symbol: settings.currencySymbol)),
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
                    );
                          },
                        )
                      : SingleChildScrollView(
                          child: DataTable(
                            columnSpacing: 24,
                            columns: const [
                              DataColumn(label: Text('#')),
                              DataColumn(label: Text('Product Name')),
                              DataColumn(label: Text('Company')),
                              DataColumn(label: Text('Category')),
                              DataColumn(label: Text('Purchase')),
                              DataColumn(label: Text('Sale')),
                              DataColumn(label: Text('Qty')),
                              DataColumn(label: Text('Actions')),
                            ],
                            rows: products.asMap().entries.map((entry) {
                              final idx = entry.key + 1;
                              final prod = entry.value;
                              return DataRow(
                                cells: [
                                  DataCell(Text('$idx')),
                                  DataCell(Text(prod.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                                  DataCell(Text(prod.company ?? 'N/A')),
                                  DataCell(Text(prod.category?.name ?? 'Uncategorized')),
                                  DataCell(Text(CurrencyFormatter.format(prod.purchasePrice, symbol: settings.currencySymbol))),
                                  DataCell(Text(CurrencyFormatter.format(prod.price, symbol: settings.currencySymbol))),
                                  DataCell(Text('${prod.quantity}')),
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
            onPressed: () {
              ref.read(productCatalogProvider.notifier).deleteProduct(product.id);
              Navigator.pop(context);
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

  void _save() {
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

    final notifier = ref.read(productCatalogProvider.notifier);
    final sku = _skuController.text.trim().isEmpty ? null : _skuController.text.trim();
    final company = _companyController.text.trim().isEmpty ? null : _companyController.text.trim();

    if (widget.product == null) {
      notifier.addProduct(
        name: name,
        price: price!,
        purchasePrice: purchasePrice,
        sku: sku,
        company: company,
        category: _selectedCategory,
        quantity: quantity,
      );
    } else {
      notifier.updateProduct(
        id: widget.product!.id,
        name: name,
        price: price!,
        purchasePrice: purchasePrice,
        sku: sku,
        company: company,
        category: _selectedCategory,
        quantity: quantity,
      );
    }

    Navigator.of(context).pop();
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
            controller: _quantityController,
            keyboardType: TextInputType.number,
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
