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

class ClientManagementScreen extends ConsumerWidget {
  const ClientManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clients = ref.watch(clientListProvider);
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

            // Spanish POS Palette Metrics Bar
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
                      const Icon(Icons.people_outline, size: 16, color: Color(0xFF92400E)),
                      const SizedBox(width: 6),
                      Text(
                        'Total Customers: ${clients.length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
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
                      const Icon(Icons.account_balance_wallet_outlined, size: 16, color: Color(0xFF991B1B)),
                      const SizedBox(width: 6),
                      Text(
                        'With Debt: ${clients.where((c) => c.balance > 0).length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF86EFAC), width: 1.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF166534)),
                      const SizedBox(width: 6),
                      Text(
                        'Zero Balance: ${clients.where((c) => c.balance <= 0).length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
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
              child: clients.isEmpty
                  ? const EmptyState(
                      title: 'No customers registered',
                      message: 'Register customers to link invoices and track order history.',
                    )
                  : isMobile
                      ? ListView.separated(
                          itemCount: clients.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final client = clients[index];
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
                                        title: Text(
                                          client.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(client.phoneNumber),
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
                                              onPressed: () => _confirmDeleteClient(context, ref, client),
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
                                DataColumn(label: Text('Nombre')),
                                DataColumn(label: Text('Telefono')),
                                DataColumn(label: Text('Direccion')),
                                DataColumn(label: Text('Ciudad')),
                                DataColumn(label: Text('Provincia')),
                                DataColumn(label: Text('Saldo')),
                                DataColumn(label: Text('Registro')),
                                DataColumn(label: Text('Acciones')),
                              ],
                              rows: clients.asMap().entries.map((entry) {
                                final idx = entry.key + 1;
                                final client = entry.value;
                                final hasDebt = client.balance > 0;
                                final hasCredit = client.balance < 0;
                                return DataRow(
                                  cells: [
                                    DataCell(Text('$idx', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B)))),
                                    DataCell(Text(client.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)))),
                                    DataCell(Text(client.phoneNumber)),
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
                                            onPressed: () => _confirmDeleteClient(context, ref, client),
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

  void _confirmDeleteClient(BuildContext context, WidgetRef ref, DBClient client) async {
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

    if (confirm == true && context.mounted) {
      try {
        await ref.read(clientListProvider.notifier).deleteClient(client.id);
        if (context.mounted) {
          AppFeedback.showSuccess(context, 'Cliente "${client.name}" eliminado correctamente.');
        }
      } catch (e) {
        if (context.mounted) {
          AppFeedback.showError(context, 'Error al eliminar cliente: $e');
        }
      }
    }
  }
}
