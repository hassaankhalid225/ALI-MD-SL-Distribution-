import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../client/presentation/controllers/client_controller.dart';
import '../../../client/presentation/widgets/register_client_dialog.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/pos_controller.dart';
import 'client_history_dialog.dart';
import 'pending_sales_dialog.dart';
import 'select_customer_dialog.dart';

class ClientSelectorHeader extends ConsumerStatefulWidget {
  const ClientSelectorHeader({super.key});

  @override
  ConsumerState<ClientSelectorHeader> createState() => _ClientSelectorHeaderState();
}

class _ClientSelectorHeaderState extends ConsumerState<ClientSelectorHeader> {
  final _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posState = ref.watch(posControllerProvider);
    final selectedClient = posState.selectedClient;
    final isDark = context.isDarkMode;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);
    final pendingCount = db.getPendingInvoices().length;

    if (selectedClient != null) {
      final hasDebt = selectedClient.balance > 0;

      // VIP Selected Customer Profile Card
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary).withValues(alpha: 0.06),
          borderRadius: AppRadiiShadows.borderRadiusMd,
          border: Border.all(
            color: primary.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: primary.withValues(alpha: 0.15),
              child: Text(
                selectedClient.name.isNotEmpty ? selectedClient.name[0].toUpperCase() : 'C',
                style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          selectedClient.name,
                          style: AppTypography.body(textPrimary).copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (selectedClient.shopName != null && selectedClient.shopName!.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            selectedClient.shopName!,
                            style: TextStyle(color: primary, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${selectedClient.phoneNumber}${selectedClient.fullAddress.isNotEmpty ? " \u00b7 ${selectedClient.fullAddress}" : ""}',
                          style: AppTypography.caption(textMuted).copyWith(fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasDebt) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                          ),
                          child: Text(
                            'Debt: ${CurrencyFormatter.format(selectedClient.balance, symbol: settings.currencySymbol)}',
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),

            // Customer Order History Button
            IconButton(
              icon: const Icon(Icons.history_outlined, size: 18),
              onPressed: () {
                _focusNode.unfocus();
                ClientHistoryDialog.show(context, selectedClient);
              },
              tooltip: 'Customer Order History',
            ),

            // Pending Sales with Badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Icons.pause_circle_outline, size: 18, color: Colors.amber),
                  onPressed: () {
                    _focusNode.unfocus();
                    PendingSalesDialog.show(context);
                  },
                  tooltip: 'Pending Sales',
                ),
                if (pendingCount > 0)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.amber,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$pendingCount',
                        style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),

            // Clear / Change Customer Button
            IconButton(
              icon: const Icon(Icons.close, size: 16, color: Colors.grey),
              onPressed: () {
                _focusNode.unfocus();
                ref.read(posControllerProvider.notifier).removeSelectedClient();
              },
              tooltip: 'Clear customer',
            ),
          ],
        ),
      );
    }

    // Search & Register Input Header (when no customer is selected)
    final results = ref.watch(clientSearchResultsProvider);
    final isSearching = _searchController.text.trim().isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): () {
                    _searchController.clear();
                    ref.read(clientSearchQueryProvider.notifier).state = '';
                    _focusNode.unfocus();
                    setState(() {});
                  },
                },
                child: AppTextField(
                  hintText: 'Search customer by name, phone, city...',
                  controller: _searchController,
                  focusNode: _focusNode,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            ref.read(clientSearchQueryProvider.notifier).state = '';
                            _focusNode.unfocus();
                            setState(() {});
                          },
                        )
                      : null,
                  onChanged: (val) {
                    ref.read(clientSearchQueryProvider.notifier).state = val;
                    setState(() {});
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Select Customer from Directory Dialog Button
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                borderRadius: AppRadiiShadows.borderRadiusMd,
                border: Border.all(color: border),
              ),
              child: IconButton(
                icon: Icon(Icons.people_outline, size: 20, color: primary),
                onPressed: () async {
                  _focusNode.unfocus();
                  await SelectCustomerDialog.show(context);
                },
                tooltip: 'Select Customer from Directory',
              ),
            ),
            const SizedBox(width: 8),

            // Pending Sales Icon Button with Live Counter Badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                    borderRadius: AppRadiiShadows.borderRadiusMd,
                    border: Border.all(color: border),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.pause_circle_outline, size: 20, color: Colors.amber),
                    onPressed: () {
                      _focusNode.unfocus();
                      PendingSalesDialog.show(context);
                    },
                    tooltip: 'Pending Sales ($pendingCount)',
                  ),
                ),
                if (pendingCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$pendingCount',
                        style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 8),

            // Register New Customer Button
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                borderRadius: AppRadiiShadows.borderRadiusMd,
                border: Border.all(color: border),
              ),
              child: IconButton(
                icon: Icon(Icons.person_add_alt_1_outlined, size: 20, color: primary),
                onPressed: () {
                  _focusNode.unfocus();
                  RegisterClientDialog.show(context);
                },
                tooltip: 'Register New Customer',
              ),
            ),
          ],
        ),

        // Inline Search Results Panel (Directly in CartPanel, zero overlay bugs)
        if (isSearching) ...[
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: AppRadiiShadows.borderRadiusMd,
              border: Border.all(color: primary.withValues(alpha: 0.35), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            constraints: const BoxConstraints(maxHeight: 220),
            child: results.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Text('No customer found.', style: TextStyle(fontSize: 12, color: textMuted)),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () {
                            _focusNode.unfocus();
                            RegisterClientDialog.show(context);
                          },
                          icon: const Icon(Icons.person_add, size: 14),
                          label: const Text('Register New', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: results.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: border),
                    itemBuilder: (context, index) {
                      final client = results[index];
                      final hasDebt = client.balance > 0;
                      return InkWell(
                        onTap: () {
                          ref.read(posControllerProvider.notifier).selectClient(client);
                          _searchController.clear();
                          ref.read(clientSearchQueryProvider.notifier).state = '';
                          _focusNode.unfocus();
                          setState(() {});
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: primary.withValues(alpha: 0.12),
                                child: Text(
                                  client.name.isNotEmpty ? client.name[0].toUpperCase() : 'C',
                                  style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            client.name,
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textPrimary),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (client.shopName != null && client.shopName!.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: primary.withValues(alpha: 0.08),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              client.shopName!,
                                              style: TextStyle(color: primary, fontSize: 10, fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${client.phoneNumber}${client.fullAddress.isNotEmpty ? " · ${client.fullAddress}" : ""}',
                                      style: TextStyle(fontSize: 11, color: textMuted),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (hasDebt)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                                  ),
                                  child: Text(
                                    CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol),
                                    style: const TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ElevatedButton(
                                onPressed: () {
                                  ref.read(posControllerProvider.notifier).selectClient(client);
                                  _searchController.clear();
                                  ref.read(clientSearchQueryProvider.notifier).state = '';
                                  _focusNode.unfocus();
                                  setState(() {});
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  minimumSize: const Size(60, 26),
                                  elevation: 0,
                                ),
                                child: const Text('Assign', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}
