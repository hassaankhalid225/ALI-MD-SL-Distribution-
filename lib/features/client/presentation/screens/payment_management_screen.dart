import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../data/models/client_model.dart';

class PaymentManagementScreen extends ConsumerStatefulWidget {
  const PaymentManagementScreen({super.key});

  @override
  ConsumerState<PaymentManagementScreen> createState() => _PaymentManagementScreenState();
}

class _PaymentManagementScreenState extends ConsumerState<PaymentManagementScreen> {
  String _searchQuery = '';
  bool _showOnlyPending = false;

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbServiceProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;
    final isMobile = screenWidth < 800;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final clients = db.searchClients(_searchQuery);
    final filteredClients = _showOnlyPending
        ? clients.where((c) => c.balance > 0).toList()
        : clients;

    final totalOutstanding = db.getClients().fold(0.0, (sum, c) => sum + c.balance);

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gestión de Pagos y Cuentas por Cobrar',
                      style: AppTypography.heading(textPrimary).copyWith(fontSize: isMobile ? 18 : 22),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Control de saldos pendientes de clientes y registro de cobros.',
                      style: AppTypography.caption(textMuted),
                    ),
                  ],
                ),
                if (!isMobile)
                  SizedBox(
                    width: 320,
                    child: AppTextField(
                      hintText: 'Buscar por cliente, telefono, tienda...',
                      prefixIcon: const Icon(Icons.search, size: 16),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ),
              ],
            ),
            if (isMobile) ...[
              const SizedBox(height: 12),
              AppTextField(
                hintText: 'Buscar por cliente, telefono, tienda...',
                prefixIcon: const Icon(Icons.search, size: 16),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ],
            const SizedBox(height: 16),

            // Summary Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.amber[700],
                    radius: 22,
                    child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SALDO TOTAL PENDIENTE DE CLIENTES',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.format(totalOutstanding, symbol: settings.currencySymbol),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: totalOutstanding > 0 ? Colors.redAccent : Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilterChip(
                    label: Text(_showOnlyPending ? 'Solo Con Deuda' : 'Todos Los Clientes'),
                    selected: _showOnlyPending,
                    onSelected: (selected) {
                      setState(() => _showOnlyPending = selected);
                    },
                    selectedColor: Colors.amber.withValues(alpha: 0.2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: border),
            const SizedBox(height: 12),

            // Client Payments List
            Expanded(
              child: filteredClients.isEmpty
                  ? EmptyState(
                      title: _showOnlyPending ? 'No hay clientes con saldo pendiente' : 'No se encontraron clientes',
                      message: 'Todos los cobros de clientes estan al dia.',
                      icon: Icons.payments_outlined,
                    )
                  : ListView.separated(
                      itemCount: filteredClients.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final client = filteredClients[index];
                        final clientInvoices = db.getInvoicesForClient(client.id);
                        final pendingInvoices = clientInvoices.where((inv) => inv.status == 'pending').toList();

                        return Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: client.balance > 0 ? Colors.amber.withValues(alpha: 0.6) : border,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14.0),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                                      child: Text(
                                        client.name.isNotEmpty ? client.name[0].toUpperCase() : 'C',
                                        style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                client.name,
                                                style: AppTypography.body(textPrimary).copyWith(fontWeight: FontWeight.bold, fontSize: 15),
                                              ),
                                              if (client.shopName != null && client.shopName!.isNotEmpty) ...[
                                                const SizedBox(width: 8),
                                                AppBadge(label: client.shopName!, variant: AppBadgeVariant.secondary),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'Tel: ${client.phoneNumber} \u00b7 ${client.fullAddress}',
                                            style: AppTypography.caption(textMuted),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Pendiente',
                                          style: AppTypography.caption(textMuted).copyWith(fontSize: 10),
                                        ),
                                        Text(
                                          CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: client.balance > 0 ? Colors.redAccent : Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const Divider(height: 18),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Pedidos Pendientes: ${pendingInvoices.length}  |  Total Histórico: ${clientInvoices.length}',
                                      style: AppTypography.caption(textMuted),
                                    ),
                                    Row(
                                      children: [
                                        AppButton.outline(
                                          label: 'Ajustar Saldo',
                                          icon: const Icon(Icons.edit_note, size: 14),
                                          onPressed: () => _showAdjustBalanceDialog(context, client),
                                        ),
                                        const SizedBox(width: 8),
                                        AppButton.primary(
                                          label: 'Registrar Pago',
                                          icon: const Icon(Icons.payment, size: 14),
                                          onPressed: () => _showRecordPaymentDialog(context, client),
                                        ),
                                      ],
                                    ),
                                  ],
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

  void _showRecordPaymentDialog(BuildContext context, DBClient client) {
    final settings = ref.read(settingsProvider);
    final amountController = TextEditingController();
    String paymentMethod = 'Efectivo';
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: Text('Registrar Pago de ${client.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Saldo Actual Pendiente:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          Text(
                            CurrencyFormatter.format(client.balance, symbol: settings.currencySymbol),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.redAccent),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: amountController,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Monto Recibido (€)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.euro, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: paymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'Metodo de Pago',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Efectivo', child: Text('Efectivo (Cash)')),
                        DropdownMenuItem(value: 'Tarjeta', child: Text('Tarjeta (Card)')),
                        DropdownMenuItem(value: 'Transferencia', child: Text('Transferencia Bancaria')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => paymentMethod = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Nota / Referencia (Opcional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final amt = double.tryParse(amountController.text);
                    if (amt == null || amt <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Ingrese un monto valido'), backgroundColor: Colors.orange),
                      );
                      return;
                    }
                    final db = ref.read(dbServiceProvider);
                    await db.recordClientPayment(client.id, amt);
                    setState(() {});
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Pago de €${amt.toStringAsFixed(2)} registrado para ${client.name}'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Confirmar Pago'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAdjustBalanceDialog(BuildContext context, DBClient client) {
    final settings = ref.read(settingsProvider);
    final balanceController = TextEditingController(text: client.balance.toStringAsFixed(2));

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Ajustar Saldo de ${client.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ingrese el nuevo saldo total pendiente para este cliente:',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Nuevo Saldo (${settings.currencySymbol})',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newBal = double.tryParse(balanceController.text);
                if (newBal == null || newBal < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ingrese un saldo valido'), backgroundColor: Colors.orange),
                  );
                  return;
                }
                final db = ref.read(dbServiceProvider);
                await db.updateClientBalance(client.id, newBal);
                setState(() {});
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Saldo actualizado a €${newBal.toStringAsFixed(2)}'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }
}
