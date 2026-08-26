import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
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
              Text('Directorio de Clientes', style: AppTypography.heading(textPrimary).copyWith(fontSize: 20)),
              const SizedBox(height: 4),
              Text('Clientes registrados y direcciones de entrega.', style: AppTypography.caption(textMuted)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: AppButton.primary(
                  label: 'Registrar Cliente',
                  icon: const Icon(Icons.person_add_outlined, size: 16),
                  fullWidth: true,
                  onPressed: () => RegisterClientDialog.show(context),
                ),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Directorio de Clientes', style: AppTypography.heading(textPrimary).copyWith(fontSize: 22)),
                      const SizedBox(height: 4),
                      Text('Clientes registrados, direcciones de entrega y historial.', style: AppTypography.caption(textMuted)),
                    ],
                  ),
                  AppButton.primary(
                    label: 'Registrar Cliente',
                    icon: const Icon(Icons.person_add_outlined, size: 16),
                    onPressed: () => RegisterClientDialog.show(context),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Divider(height: 1, color: border),
            const SizedBox(height: 16),

            Expanded(
              child: clients.isEmpty
                  ? const EmptyState(
                      title: 'No hay clientes registrados',
                      message: 'Registre clientes para vincular facturas y mantener el historial.',
                    )
                  : isMobile
                      ? ListView.separated(
                          itemCount: clients.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final client = clients[index];
                            return Card(
                              child: ListTile(
                                title: Text(client.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(client.phoneNumber),
                                    if (client.fullAddress.isNotEmpty)
                                      Text(
                                        client.fullAddress,
                                        style: AppTypography.caption(textMuted),
                                      ),
                                    if (client.balance != 0)
                                      Text(
                                        'Saldo: ${CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol)}',
                                        style: AppTypography.caption(
                                          client.balance < 0 ? AppColors.destructive : AppColors.success,
                                        ),
                                      ),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: Text(
                                  DateFormatter.formatDateOnly(client.createdAt),
                                  style: AppTypography.caption(textMuted),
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
                              DataColumn(label: Text('Nombre')),
                              DataColumn(label: Text('Telefono')),
                              DataColumn(label: Text('Direccion')),
                              DataColumn(label: Text('Ciudad')),
                              DataColumn(label: Text('Provincia')),
                              DataColumn(label: Text('Saldo')),
                              DataColumn(label: Text('Registro')),
                            ],
                            rows: clients.asMap().entries.map((entry) {
                              final idx = entry.key + 1;
                              final client = entry.value;
                              return DataRow(
                                cells: [
                                  DataCell(Text('$idx')),
                                  DataCell(Text(client.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(client.phoneNumber)),
                                  DataCell(Text(client.fullAddress.isNotEmpty ? client.fullAddress : 'N/A')),
                                  DataCell(Text(client.city.isNotEmpty ? client.city : 'N/A')),
                                  DataCell(Text(client.province.isNotEmpty ? client.province : 'N/A')),
                                  DataCell(Text(CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol))),
                                  DataCell(Text(DateFormatter.formatDateOnly(client.createdAt))),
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
}
