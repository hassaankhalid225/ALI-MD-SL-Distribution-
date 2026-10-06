import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/client_model.dart';
import '../controllers/client_controller.dart';
import '../widgets/register_client_dialog.dart';

class ClientManagementScreen extends ConsumerStatefulWidget {
  const ClientManagementScreen({super.key});

  @override
  ConsumerState<ClientManagementScreen> createState() => _ClientManagementScreenState();
}

class _ClientManagementScreenState extends ConsumerState<ClientManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _balanceFilter = 'ALL'; // 'ALL', 'DEBT', 'ZERO'
  String _selectedCity = 'ALL';
  String _sortBy = 'NAME_ASC'; // 'NAME_ASC', 'NAME_DESC', 'DEBT_DESC', 'RECENT'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _balanceFilter = 'ALL';
      _selectedCity = 'ALL';
      _sortBy = 'NAME_ASC';
    });
  }

  @override
  Widget build(BuildContext context) {
    final clients = ref.watch(clientListProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    // Extract unique non-empty cities for filter
    final cities = <String>{};
    for (final c in clients) {
      final city = c.city.trim();
      if (city.isNotEmpty) {
        cities.add(city);
      }
    }
    final sortedCities = cities.toList()..sort();

    // Counts
    final debtCount = clients.where((c) => c.balance > 0).length;
    final zeroCount = clients.where((c) => c.balance <= 0).length;

    // Filter clients
    final filteredClients = clients.where((client) {
      // 1. Search Query
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final nameMatch = client.name.toLowerCase().contains(q);
        final phoneMatch = client.phoneNumber.toLowerCase().contains(q);
        final shopMatch = (client.shopName ?? '').toLowerCase().contains(q);
        final cityMatch = client.city.toLowerCase().contains(q);
        final provMatch = client.province.toLowerCase().contains(q);
        final addrMatch = client.fullAddress.toLowerCase().contains(q);
        final cnicMatch = (client.cnic ?? '').toLowerCase().contains(q);
        if (!nameMatch && !phoneMatch && !shopMatch && !cityMatch && !provMatch && !addrMatch && !cnicMatch) {
          return false;
        }
      }

      // 2. Balance Filter
      if (_balanceFilter == 'DEBT' && client.balance <= 0) {
        return false;
      } else if (_balanceFilter == 'ZERO' && client.balance > 0) {
        return false;
      }

      // 3. City Filter
      if (_selectedCity != 'ALL' && client.city.trim().toLowerCase() != _selectedCity.toLowerCase()) {
        return false;
      }

      return true;
    }).toList();

    // Sort clients
    switch (_sortBy) {
      case 'NAME_ASC':
        filteredClients.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case 'NAME_DESC':
        filteredClients.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        break;
      case 'DEBT_DESC':
        filteredClients.sort((a, b) => b.balance.compareTo(a.balance));
        break;
      case 'RECENT':
        filteredClients.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }

    final hasActiveFilters = _searchQuery.isNotEmpty || _balanceFilter != 'ALL' || _selectedCity != 'ALL' || _sortBy != 'NAME_ASC';

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              Text('Customer Directory', style: AppTypography.heading(textPrimary).copyWith(fontSize: 20)),
              const SizedBox(height: 4),
              Text('Registered customers and delivery addresses.', style: AppTypography.caption(textMuted)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const AppReloadButton(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton.primary(
                      label: 'Register Customer',
                      icon: const Icon(Icons.person_add_outlined, size: 16),
                      fullWidth: true,
                      onPressed: () => RegisterClientDialog.show(context),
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
                      Text('Customer Directory', style: AppTypography.heading(textPrimary).copyWith(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text('Registered customers, delivery addresses, and order history.', style: AppTypography.caption(textMuted)),
                    ],
                  ),
                  Row(
                    children: [
                      const AppReloadButton(),
                      const SizedBox(width: 10),
                      AppButton.primary(
                        label: 'Register Customer',
                        icon: const Icon(Icons.person_add_outlined, size: 16),
                        onPressed: () => RegisterClientDialog.show(context),
                      ),
                    ],
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // Spanish POS Palette Metrics Bar (Interactive)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                InkWell(
                  onTap: () {
                    setState(() => _balanceFilter = 'ALL');
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _balanceFilter == 'ALL' ? const Color(0xFFB45309) : const Color(0xFFF6CA38),
                        width: _balanceFilter == 'ALL' ? 2.0 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline, size: 16, color: Color(0xFF92400E)),
                        const SizedBox(width: 6),
                        Text(
                          'Total Customers: ${clients.length}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _balanceFilter = _balanceFilter == 'DEBT' ? 'ALL' : 'DEBT';
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _balanceFilter == 'DEBT' ? const Color(0xFFDC2626) : const Color(0xFFFCA5A5),
                        width: _balanceFilter == 'DEBT' ? 2.0 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.account_balance_wallet_outlined, size: 16, color: Color(0xFF991B1B)),
                        const SizedBox(width: 6),
                        Text(
                          'With Debt: $debtCount',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _balanceFilter = _balanceFilter == 'ZERO' ? 'ALL' : 'ZERO';
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _balanceFilter == 'ZERO' ? const Color(0xFF166534) : const Color(0xFF86EFAC),
                        width: _balanceFilter == 'ZERO' ? 2.0 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF166534)),
                        const SizedBox(width: 6),
                        Text(
                          'Zero Balance: $zeroCount',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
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
                    // Filter Chips & Dropdowns (Mobile Scrollable)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip(
                            label: 'All',
                            isSelected: _balanceFilter == 'ALL',
                            onTap: () => setState(() => _balanceFilter = 'ALL'),
                            context: context,
                          ),
                          const SizedBox(width: 6),
                          _buildFilterChip(
                            label: 'With Debt ($debtCount)',
                            isSelected: _balanceFilter == 'DEBT',
                            onTap: () => setState(() => _balanceFilter = _balanceFilter == 'DEBT' ? 'ALL' : 'DEBT'),
                            activeColor: const Color(0xFF991B1B),
                            activeBgColor: const Color(0xFFFEE2E2),
                            activeBorderColor: const Color(0xFFDC2626),
                            context: context,
                          ),
                          const SizedBox(width: 6),
                          _buildFilterChip(
                            label: 'Zero Balance ($zeroCount)',
                            isSelected: _balanceFilter == 'ZERO',
                            onTap: () => setState(() => _balanceFilter = _balanceFilter == 'ZERO' ? 'ALL' : 'ZERO'),
                            activeColor: const Color(0xFF166534),
                            activeBgColor: const Color(0xFFDCFCE7),
                            activeBorderColor: const Color(0xFF166534),
                            context: context,
                          ),
                          if (sortedCities.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _buildCityDropdown(sortedCities, isDark, border, textPrimary, textMuted),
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
                        // Status Filter Chips
                        _buildFilterChip(
                          label: 'All (${clients.length})',
                          isSelected: _balanceFilter == 'ALL',
                          onTap: () => setState(() => _balanceFilter = 'ALL'),
                          context: context,
                        ),
                        const SizedBox(width: 6),
                        _buildFilterChip(
                          label: 'With Debt ($debtCount)',
                          isSelected: _balanceFilter == 'DEBT',
                          onTap: () => setState(() => _balanceFilter = _balanceFilter == 'DEBT' ? 'ALL' : 'DEBT'),
                          activeColor: const Color(0xFF991B1B),
                          activeBgColor: const Color(0xFFFEE2E2),
                          activeBorderColor: const Color(0xFFDC2626),
                          context: context,
                        ),
                        const SizedBox(width: 6),
                        _buildFilterChip(
                          label: 'Zero Balance ($zeroCount)',
                          isSelected: _balanceFilter == 'ZERO',
                          onTap: () => setState(() => _balanceFilter = _balanceFilter == 'ZERO' ? 'ALL' : 'ZERO'),
                          activeColor: const Color(0xFF166534),
                          activeBgColor: const Color(0xFFDCFCE7),
                          activeBorderColor: const Color(0xFF166534),
                          context: context,
                        ),
                        if (sortedCities.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          _buildCityDropdown(sortedCities, isDark, border, textPrimary, textMuted),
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
                  // Counter summary
                  if (hasActiveFilters || filteredClients.length != clients.length) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.filter_list, size: 14, color: textMuted),
                        const SizedBox(width: 4),
                        Text(
                          'Showing ${filteredClients.length} of ${clients.length} customers',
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
              child: clients.isEmpty
                  ? const EmptyState(
                      title: 'No customers registered',
                      message: 'Register customers to link invoices and track order history.',
                    )
                  : filteredClients.isEmpty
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
                                child: const Icon(Icons.person_search_outlined, size: 36, color: Color(0xFF94A3B8)),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No customers found',
                                style: AppTypography.heading(textPrimary).copyWith(fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'No customer matches your search query or selected filters.',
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
                              itemCount: filteredClients.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final client = filteredClients[index];
                                final hasDebt = client.balance > 0;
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
                                          color: hasDebt ? const Color(0xFFEF4444) : const Color(0xFFF6CA38),
                                        ),
                                        Expanded(
                                          child: ListTile(
                                            leading: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF3C7),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFFF6CA38), width: 1),
                                              ),
                                              child: const Icon(Icons.person_outline, size: 20, color: Color(0xFF92400E)),
                                            ),
                                            title: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    client.name,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                                  ),
                                                ),
                                                if (client.shopName != null && client.shopName!.trim().isNotEmpty) ...[
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFFEF3C7),
                                                      borderRadius: BorderRadius.circular(4),
                                                      border: Border.all(color: const Color(0xFFF6CA38), width: 0.8),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        const Icon(Icons.storefront_outlined, size: 11, color: Color(0xFF92400E)),
                                                        const SizedBox(width: 3),
                                                        Text(
                                                          client.shopName!,
                                                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            subtitle: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                if (client.phoneNumber.isNotEmpty) Text(client.phoneNumber),
                                                if (client.fullAddress.isNotEmpty)
                                                  Text(
                                                    client.fullAddress,
                                                    style: AppTypography.caption(textMuted),
                                                  ),
                                                const SizedBox(height: 4),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: hasDebt ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                                                    borderRadius: BorderRadius.circular(4),
                                                    border: Border.all(color: hasDebt ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC), width: 0.8),
                                                  ),
                                                  child: Text(
                                                    'Saldo: ${CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol)}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                      color: hasDebt ? const Color(0xFFDC2626) : const Color(0xFF166534),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            isThreeLine: true,
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  DateFormatter.formatDateOnly(client.createdAt),
                                                  style: AppTypography.caption(textMuted),
                                                ),
                                                const SizedBox(width: 4),
                                                IconButton(
                                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                                  tooltip: 'Editar Cliente',
                                                  onPressed: () => RegisterClientDialog.show(context, clientToEdit: client),
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
                                                  tooltip: 'Eliminar Cliente',
                                                  onPressed: () => _confirmDeleteClient(context, client),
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
                                  columnSpacing: 20,
                                  columns: const [
                                    DataColumn(label: Text('#')),
                                    DataColumn(label: Text('Nombre / Tienda')),
                                    DataColumn(label: Text('Telefono')),
                                    DataColumn(label: Text('Direccion')),
                                    DataColumn(label: Text('Ciudad')),
                                    DataColumn(label: Text('Provincia')),
                                    DataColumn(label: Text('Saldo')),
                                    DataColumn(label: Text('Registro')),
                                    DataColumn(label: Text('Acciones')),
                                  ],
                                  rows: filteredClients.asMap().entries.map((entry) {
                                    final idx = entry.key + 1;
                                    final client = entry.value;
                                    final hasDebt = client.balance > 0;
                                    final hasCredit = client.balance < 0;
                                    return DataRow(
                                      cells: [
                                        DataCell(Text('$idx', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B)))),
                                        DataCell(
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(client.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                                              if (client.shopName != null && client.shopName!.trim().isNotEmpty) ...[
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Icon(Icons.storefront_outlined, size: 11, color: Color(0xFFD97706)),
                                                    const SizedBox(width: 3),
                                                    Text(
                                                      client.shopName!,
                                                      style: const TextStyle(fontSize: 11, color: Color(0xFFB45309), fontWeight: FontWeight.w600),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        DataCell(Text(client.phoneNumber.isNotEmpty ? client.phoneNumber : 'N/A')),
                                        DataCell(Text(client.fullAddress.isNotEmpty ? client.fullAddress : 'N/A')),
                                        DataCell(Text(client.city.isNotEmpty ? client.city : 'N/A')),
                                        DataCell(Text(client.province.isNotEmpty ? client.province : 'N/A')),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                            decoration: BoxDecoration(
                                              color: hasDebt
                                                  ? const Color(0xFFFEE2E2)
                                                  : (hasCredit ? const Color(0xFFDBEAFE) : const Color(0xFFF1F5F9)),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(
                                                color: hasDebt
                                                    ? const Color(0xFFFCA5A5)
                                                    : (hasCredit ? const Color(0xFF93C5FD) : const Color(0xFFCBD5E1)),
                                                width: 0.9,
                                              ),
                                            ),
                                            child: Text(
                                              CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: hasDebt
                                                    ? const Color(0xFFDC2626)
                                                    : (hasCredit ? const Color(0xFF1D4ED8) : const Color(0xFF475569)),
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(Text(DateFormatter.formatDateOnly(client.createdAt), style: const TextStyle(color: Color(0xFF64748B)))),
                                        DataCell(
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(Icons.edit_outlined, size: 18),
                                                tooltip: 'Editar Cliente',
                                                onPressed: () => RegisterClientDialog.show(context, clientToEdit: client),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
                                                tooltip: 'Eliminar Cliente',
                                                onPressed: () => _confirmDeleteClient(context, client),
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
          hintText: 'Search by name, phone, shop, city, address...',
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

  Widget _buildCityDropdown(List<String> cities, bool isDark, Color border, Color textPrimary, Color textMuted) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _selectedCity != 'ALL' ? const Color(0xFFF6CA38) : border,
          width: _selectedCity != 'ALL' ? 1.5 : 1.0,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCity,
          isDense: true,
          icon: Icon(Icons.location_city_outlined, size: 16, color: _selectedCity != 'ALL' ? const Color(0xFF92400E) : textMuted),
          style: TextStyle(
            fontSize: 12,
            color: _selectedCity != 'ALL' ? const Color(0xFF92400E) : textPrimary,
            fontWeight: _selectedCity != 'ALL' ? FontWeight.bold : FontWeight.w500,
          ),
          dropdownColor: isDark ? AppColors.darkCard : Colors.white,
          items: [
            const DropdownMenuItem(value: 'ALL', child: Text('All Cities')),
            ...cities.map((city) => DropdownMenuItem(value: city, child: Text(city))),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedCity = val);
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
            DropdownMenuItem(value: 'DEBT_DESC', child: Text('Sort: Highest Debt')),
            DropdownMenuItem(value: 'RECENT', child: Text('Sort: Newest First')),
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

  void _confirmDeleteClient(BuildContext context, DBClient client) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 22),
            SizedBox(width: 8),
            Text('Eliminar Cliente'),
          ],
        ),
        content: Text(
          '¿Está seguro de que desea eliminar a "${client.name}"?\nEsta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted && context.mounted) {
      try {
        await ref.read(clientListProvider.notifier).deleteClient(client.id);
        if (mounted && context.mounted) {
          AppFeedback.showSuccess(context, 'Cliente "${client.name}" eliminado correctamente.');
        }
      } catch (e) {
        if (mounted && context.mounted) {
          AppFeedback.showError(context, 'Error al eliminar cliente: $e');
        }
      }
    }
  }
}
