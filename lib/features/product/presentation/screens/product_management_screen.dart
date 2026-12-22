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
import '../widgets/sort_order_dialogs.dart';

class ProductManagementScreen extends ConsumerStatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  ConsumerState<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends ConsumerState<ProductManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _selectedCategoryId;
  String _stockFilter = 'ALL'; // 'ALL', 'IN_STOCK', 'LOW_NEGATIVE'
  String _selectedCompany = 'ALL';
  String _sortBy = 'NAME_ASC'; // 'NAME_ASC', 'NAME_DESC', 'PRICE_ASC', 'PRICE_DESC', 'STOCK_DESC', 'STOCK_ASC'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedCategoryId = null;
      _stockFilter = 'ALL';
      _selectedCompany = 'ALL';
      _sortBy = 'NAME_ASC';
    });
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productCatalogProvider);
    final categories = ref.watch(categoryListProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    // Unique non-empty companies
    final companies = <String>{};
    for (final p in products) {
      final comp = p.company?.trim() ?? '';
      if (comp.isNotEmpty) {
        companies.add(comp);
      }
    }
    final sortedCompanies = companies.toList()..sort();

    // Counts
    final inStockCount = products.where((p) => p.quantity > 0).length;
    final lowStockCount = products.where((p) => p.quantity <= 0).length;

    // Filter products
    final filteredProducts = products.where((prod) {
      // 1. Search Query
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final nameMatch = prod.name.toLowerCase().contains(q);
        final skuMatch = (prod.sku ?? '').toLowerCase().contains(q);
        final compMatch = (prod.company ?? '').toLowerCase().contains(q);
        final catMatch = (prod.category?.name ?? '').toLowerCase().contains(q);
        if (!nameMatch && !skuMatch && !compMatch && !catMatch) {
          return false;
        }
      }

      // 2. Category Filter
      if (_selectedCategoryId != null) {
        if (prod.category?.id != _selectedCategoryId) {
          return false;
        }
      }

      // 3. Stock Filter
      if (_stockFilter == 'IN_STOCK' && prod.quantity <= 0) {
        return false;
      } else if (_stockFilter == 'LOW_NEGATIVE' && prod.quantity > 0) {
        return false;
      }

      // 4. Company Filter
      if (_selectedCompany != 'ALL' && (prod.company?.trim().toLowerCase() ?? '') != _selectedCompany.toLowerCase()) {
        return false;
      }

      return true;
    }).toList();

    // Sort products
    switch (_sortBy) {
      case 'NAME_ASC':
        filteredProducts.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case 'NAME_DESC':
        filteredProducts.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        break;
      case 'PRICE_ASC':
        filteredProducts.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'PRICE_DESC':
        filteredProducts.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'STOCK_ASC':
        filteredProducts.sort((a, b) => a.quantity.compareTo(b.quantity));
        break;
      case 'STOCK_DESC':
        filteredProducts.sort((a, b) => b.quantity.compareTo(a.quantity));
        break;
    }

    final hasActiveFilters = _searchQuery.isNotEmpty ||
        _selectedCategoryId != null ||
        _stockFilter != 'ALL' ||
        _selectedCompany != 'ALL' ||
        _sortBy != 'NAME_ASC';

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
                  const SortOrderMenuButton(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton.primary(
                      label: 'Add Product',
                      icon: const Icon(Icons.add, size: 16),
                      fullWidth: true,
                      onPressed: () => _showProductDialog(context),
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
                      const SortOrderMenuButton(),
                      const SizedBox(width: 10),
                      AppButton.primary(
                        label: 'Add Product',
                        icon: const Icon(Icons.add, size: 16),
                        onPressed: () => _showProductDialog(context),
                      ),
                    ],
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // Top Metric Bar matching the Spanish POS info strip (Interactive)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _stockFilter = 'ALL';
                      _selectedCategoryId = null;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _stockFilter == 'ALL' && _selectedCategoryId == null ? const Color(0xFFB45309) : const Color(0xFFF6CA38),
                        width: _stockFilter == 'ALL' && _selectedCategoryId == null ? 2.0 : 1.0,
                      ),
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
                        'Categories: ${categories.length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF9A3412)),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _stockFilter = _stockFilter == 'IN_STOCK' ? 'ALL' : 'IN_STOCK';
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _stockFilter == 'IN_STOCK' ? const Color(0xFF4ADE80) : Colors.transparent,
                        width: _stockFilter == 'IN_STOCK' ? 2.0 : 0.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF4ADE80)),
                        const SizedBox(width: 6),
                        Text(
                          'In Stock: $inStockCount',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _stockFilter = _stockFilter == 'LOW_NEGATIVE' ? 'ALL' : 'LOW_NEGATIVE';
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _stockFilter == 'LOW_NEGATIVE' ? const Color(0xFFDC2626) : const Color(0xFFFCA5A5),
                        width: _stockFilter == 'LOW_NEGATIVE' ? 2.0 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFF991B1B)),
                        const SizedBox(width: 6),
                        Text(
                          'Negative / Low: $lowStockCount',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Search and Filter Controls Toolbar
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isMobile) ...[
                    // Search Input (Mobile)
                    _buildSearchField(isDark, border, textPrimary, textMuted),
                    const SizedBox(height: 10),
                    // Stock & Dropdowns row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip(
                            label: 'All Stock',
                            isSelected: _stockFilter == 'ALL',
                            onTap: () => setState(() => _stockFilter = 'ALL'),
                            context: context,
                          ),
                          const SizedBox(width: 6),
                          _buildFilterChip(
                            label: 'In Stock ($inStockCount)',
                            isSelected: _stockFilter == 'IN_STOCK',
                            onTap: () => setState(() => _stockFilter = _stockFilter == 'IN_STOCK' ? 'ALL' : 'IN_STOCK'),
                            activeColor: const Color(0xFF166534),
                            activeBgColor: const Color(0xFFDCFCE7),
                            activeBorderColor: const Color(0xFF166534),
                            context: context,
                          ),
                          const SizedBox(width: 6),
                          _buildFilterChip(
                            label: 'Low / Negative ($lowStockCount)',
                            isSelected: _stockFilter == 'LOW_NEGATIVE',
                            onTap: () => setState(() => _stockFilter = _stockFilter == 'LOW_NEGATIVE' ? 'ALL' : 'LOW_NEGATIVE'),
                            activeColor: const Color(0xFF991B1B),
                            activeBgColor: const Color(0xFFFEE2E2),
                            activeBorderColor: const Color(0xFFDC2626),
                            context: context,
                          ),
                          if (sortedCompanies.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _buildCompanyDropdown(sortedCompanies, isDark, border, textPrimary, textMuted),
                          ],
                          const SizedBox(width: 8),
                          _buildSortDropdown(isDark, border, textPrimary, textMuted),
                          if (hasActiveFilters) ...[
                            const SizedBox(width: 8),
                            _buildClearButton(),
                          ],
                        ],
                      ),
                    ),
                  ] else ...[
                    // Desktop Filter Toolbar
                    Row(
                      children: [
                        // Search Field
                        Expanded(
                          flex: 3,
                          child: _buildSearchField(isDark, border, textPrimary, textMuted),
                        ),
                        const SizedBox(width: 10),
                        // Stock Status Filter Chips
                        _buildFilterChip(
                          label: 'All (${products.length})',
                          isSelected: _stockFilter == 'ALL',
                          onTap: () => setState(() => _stockFilter = 'ALL'),
                          context: context,
                        ),
                        const SizedBox(width: 6),
                        _buildFilterChip(
                          label: 'In Stock ($inStockCount)',
                          isSelected: _stockFilter == 'IN_STOCK',
                          onTap: () => setState(() => _stockFilter = _stockFilter == 'IN_STOCK' ? 'ALL' : 'IN_STOCK'),
                          activeColor: const Color(0xFF166534),
                          activeBgColor: const Color(0xFFDCFCE7),
                          activeBorderColor: const Color(0xFF166534),
                          context: context,
                        ),
                        const SizedBox(width: 6),
                        _buildFilterChip(
                          label: 'Low / Negative ($lowStockCount)',
                          isSelected: _stockFilter == 'LOW_NEGATIVE',
                          onTap: () => setState(() => _stockFilter = _stockFilter == 'LOW_NEGATIVE' ? 'ALL' : 'LOW_NEGATIVE'),
                          activeColor: const Color(0xFF991B1B),
                          activeBgColor: const Color(0xFFFEE2E2),
                          activeBorderColor: const Color(0xFFDC2626),
                          context: context,
                        ),
                        if (sortedCompanies.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          _buildCompanyDropdown(sortedCompanies, isDark, border, textPrimary, textMuted),
                        ],
                        const SizedBox(width: 8),
                        _buildSortDropdown(isDark, border, textPrimary, textMuted),
                        if (hasActiveFilters) ...[
                          const SizedBox(width: 8),
                          _buildClearButton(),
                        ],
                      ],
                    ),
                  ],

                  // Category Filter Chips Strip (All visible on screen, wrapped)
                  if (categories.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.label_outlined, size: 14, color: textMuted),
                              const SizedBox(width: 6),
                              Text('Category: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textMuted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _buildCategoryChip(
                                label: 'All Categories',
                                isSelected: _selectedCategoryId == null,
                                onTap: () => setState(() => _selectedCategoryId = null),
                                context: context,
                              ),
                              ...categories.map((cat) {
                                final catProductCount = products.where((p) => p.category?.id == cat.id).length;
                                return _buildCategoryChip(
                                  label: '${cat.name} ($catProductCount)',
                                  isSelected: _selectedCategoryId == cat.id,
                                  onTap: () => setState(() {
                                    _selectedCategoryId = _selectedCategoryId == cat.id ? null : cat.id;
                                  }),
                                  context: context,
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Counter summary
                  if (hasActiveFilters || filteredProducts.length != products.length) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.filter_list, size: 14, color: textMuted),
                        const SizedBox(width: 4),
                        Text(
                          'Showing ${filteredProducts.length} of ${products.length} products',
                          style: TextStyle(fontSize: 12, color: textMuted, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            Expanded(
              child: products.isEmpty
                  ? const EmptyState(
                      title: 'No products in catalog',
                      message: 'Click "Add Product" above to create your first catalog product.',
                    )
                  : filteredProducts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkCard : const Color(0xFFF1F5F9),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.search_off_outlined, size: 36, color: Color(0xFF94A3B8)),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No products found',
                                style: AppTypography.heading(textPrimary).copyWith(fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'No products match your search query or selected filters.',
                                style: AppTypography.caption(textMuted),
                              ),
                              const SizedBox(height: 12),
                              AppButton.outline(
                                label: 'Clear Filters',
                                icon: const Icon(Icons.filter_alt_off, size: 16),
                                onPressed: _clearFilters,
                              ),
                            ],
                          ),
                        )
                      : isMobile
                          ? ListView.separated(
                              itemCount: filteredProducts.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                    final prod = filteredProducts[index];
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
                                      onPressed: () => _showProductDialog(context, product: prod),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.destructive),
                                      onPressed: () => _confirmDelete(context, prod),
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
                              rows: filteredProducts.asMap().entries.map((entry) {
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
                                            onPressed: () => _showProductDialog(context, product: prod),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.destructive),
                                            onPressed: () => _confirmDelete(context, prod),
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

  Widget _buildSearchField(bool isDark, Color border, Color textPrimary, Color textMuted) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val.trim()),
        style: TextStyle(fontSize: 13, color: textPrimary),
        decoration: InputDecoration(
          hintText: 'Search products by name, SKU, company, category...',
          hintStyle: TextStyle(fontSize: 12.5, color: textMuted),
          prefixIcon: Icon(Icons.search, size: 18, color: textMuted),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required BuildContext context,
    Color? activeColor,
    Color? activeBgColor,
    Color? activeBorderColor,
  }) {
    final isDark = context.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? (activeBgColor ?? const Color(0xFFFEF3C7))
              : (isDark ? AppColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? (activeBorderColor ?? const Color(0xFFF6CA38))
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? (activeColor ?? const Color(0xFF92400E))
                : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required BuildContext context,
  }) {
    final isDark = context.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFFFEDD5)
              : (isDark ? AppColors.darkCard : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? const Color(0xFFFDBA74) : (isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0)),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? const Color(0xFF9A3412)
                : (isDark ? AppColors.darkTextPrimary : const Color(0xFF475569)),
          ),
        ),
      ),
    );
  }

  Widget _buildCompanyDropdown(List<String> companies, bool isDark, Color border, Color textPrimary, Color textMuted) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _selectedCompany != 'ALL' ? const Color(0xFFF6CA38) : border,
          width: _selectedCompany != 'ALL' ? 1.5 : 1.0,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCompany,
          isDense: true,
          icon: Icon(Icons.business_outlined, size: 16, color: _selectedCompany != 'ALL' ? const Color(0xFF92400E) : textMuted),
          style: TextStyle(
            fontSize: 12,
            color: _selectedCompany != 'ALL' ? const Color(0xFF92400E) : textPrimary,
            fontWeight: _selectedCompany != 'ALL' ? FontWeight.bold : FontWeight.w500,
          ),
          dropdownColor: isDark ? AppColors.darkCard : Colors.white,
          items: [
            const DropdownMenuItem(value: 'ALL', child: Text('All Companies')),
            ...companies.map((c) => DropdownMenuItem(value: c, child: Text(c))),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedCompany = val);
          },
        ),
      ),
    );
  }

  Widget _buildSortDropdown(bool isDark, Color border, Color textPrimary, Color textMuted) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _sortBy != 'NAME_ASC' ? const Color(0xFFF6CA38) : border,
          width: _sortBy != 'NAME_ASC' ? 1.5 : 1.0,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _sortBy,
          isDense: true,
          icon: Icon(Icons.sort, size: 16, color: _sortBy != 'NAME_ASC' ? const Color(0xFF92400E) : textMuted),
          style: TextStyle(
            fontSize: 12,
            color: _sortBy != 'NAME_ASC' ? const Color(0xFF92400E) : textPrimary,
            fontWeight: _sortBy != 'NAME_ASC' ? FontWeight.bold : FontWeight.w500,
          ),
          dropdownColor: isDark ? AppColors.darkCard : Colors.white,
          items: const [
            DropdownMenuItem(value: 'NAME_ASC', child: Text('Sort: Name (A-Z)')),
            DropdownMenuItem(value: 'NAME_DESC', child: Text('Sort: Name (Z-A)')),
            DropdownMenuItem(value: 'PRICE_ASC', child: Text('Sort: Price (Low → High)')),
            DropdownMenuItem(value: 'PRICE_DESC', child: Text('Sort: Price (High → Low)')),
            DropdownMenuItem(value: 'STOCK_DESC', child: Text('Sort: Stock (High → Low)')),
            DropdownMenuItem(value: 'STOCK_ASC', child: Text('Sort: Stock (Low → High)')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _sortBy = val);
          },
        ),
      ),
    );
  }

  Widget _buildClearButton() {
    return InkWell(
      onTap: _clearFilters,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.filter_alt_off_outlined, size: 14, color: Color(0xFFDC2626)),
            SizedBox(width: 4),
            Text(
              'Clear',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
            ),
          ],
        ),
      ),
    );
  }

  void _showProductDialog(BuildContext context, {DBProduct? product}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProductFormDialog(product: product),
    );
  }

  void _confirmDelete(BuildContext context, DBProduct product) {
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
