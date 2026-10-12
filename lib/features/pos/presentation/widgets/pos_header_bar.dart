import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/widgets/app_reload_button.dart';
import '../controllers/pos_controller.dart';
import 'pending_sales_dialog.dart';
import '../../../billing/presentation/controllers/invoice_history_controller.dart';

class PosHeaderBar extends ConsumerWidget {
  final VoidCallback onOpenCashDrawer;

  const PosHeaderBar({
    super.key,
    required this.onOpenCashDrawer,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posState = ref.watch(posControllerProvider);
    final db = ref.watch(dbServiceProvider);
    final pendingCount = ref.watch(pendingInvoicesCountProvider);

    final ticketSeq = db.getNextTicketSequence();
    final customerName = posState.selectedClient?.name ?? '1 - General Customer';

    return Container(
      height: 60,
      decoration: const BoxDecoration(
        color: Color(0xFF232F3E), // Dark slate blue matching Image 2
        border: Border(
          bottom: BorderSide(color: Color(0xFF131A22), width: 1.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: [
          // LEFT: Legacy System Metadata Grid
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _infoItem('Sale:', '#${19700 + ticketSeq}'),
                    const SizedBox(width: 14),
                    _infoItem('Ticket:', '#${5100 + ticketSeq}'),
                    const SizedBox(width: 14),
                    _infoItem('Cashier:', 'Waqas'),
                    const SizedBox(width: 14),
                    _infoItem('Warehouse:', '01 - General'),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    _infoItem('Rate:', 'Default'),
                    const SizedBox(width: 14),
                    _infoItem('POS:', 'POS1'),
                    const SizedBox(width: 14),
                    _infoItem('Table:', posState.tableNumber),
                    const SizedBox(width: 14),
                    Flexible(
                      child: _infoItem('Customer:', customerName, isHighlight: true),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // RIGHT: Action buttons matching Image 2
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _HeaderActionButton(
                icon: Icons.refresh_rounded,
                label: 'Refresh',
                onTap: () => refreshAppData(ref, context),
              ),
              const SizedBox(width: 4),
              _HeaderActionButton(
                icon: Icons.star_border,
                label: 'Change Rate',
                onTap: () => _showRateDialog(context),
              ),
              const SizedBox(width: 4),
              _HeaderActionButton(
                icon: Icons.table_restaurant_outlined,
                label: 'Table Map',
                onTap: () => _showTableDialog(context, ref),
              ),
              const SizedBox(width: 4),
              _HeaderActionButton(
                icon: Icons.attach_file,
                label: 'Pending Sales',
                badgeCount: pendingCount,
                onTap: () => PendingSalesDialog.show(context),
              ),
              const SizedBox(width: 4),
              _HeaderActionButton(
                icon: Icons.switch_account_outlined,
                label: 'Change Cashier',
                onTap: () => _showCashierDialog(context),
              ),
              const SizedBox(width: 4),
              _HeaderActionButton(
                icon: Icons.print_outlined,
                label: 'Printer Ready',
                indicatorColor: Colors.greenAccent,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Printer status: Ready & Online'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(width: 4),
              _HeaderActionButton(
                icon: Icons.point_of_sale_outlined,
                label: 'Open Drawer',
                hotkey: 'F3',
                onTap: onOpenCashDrawer,
              ),
              const SizedBox(width: 4),
              _HeaderActionButton(
                icon: Icons.power_settings_new,
                label: 'EXIT',
                isExit: true,
                onTap: () => _showExitMenu(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoItem(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF90A4AE),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            color: isHighlight ? const Color(0xFF64B5F6) : Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  void _showRateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Price Rate / Tariff'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Default Rate (Standard)'),
              leading: const Icon(Icons.check_circle, color: Colors.green),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              title: const Text('Wholesale / Distribution Rate'),
              leading: const Icon(Icons.circle_outlined),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              title: const Text('Special Hospitality Rate'),
              leading: const Icon(Icons.circle_outlined),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showTableDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: ref.read(posControllerProvider).tableNumber);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assign Table / Room'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Table Number / Name',
                hintText: 'e.g. Table 4, Bar 2, Salon A',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['---', 'Table 1', 'Table 2', 'Table 3', 'Table 4', 'Bar 1', 'Terrace 1'].map((t) {
                return ActionChip(
                  label: Text(t),
                  onPressed: () {
                    ref.read(posControllerProvider.notifier).setTableNumber(t);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              ref.read(posControllerProvider.notifier).setTableNumber(controller.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Save Table'),
          ),
        ],
      ),
    );
  }

  void _showCashierDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Active Cashier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(child: Text('W')),
              title: const Text('Waqas (Active)'),
              subtitle: const Text('Administrator · Shift 1'),
              trailing: const Icon(Icons.check, color: Colors.green),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              leading: const CircleAvatar(child: Text('A')),
              title: const Text('Ali'),
              subtitle: const Text('Manager'),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              leading: const CircleAvatar(child: Text('C')),
              title: const Text('Cashier 2'),
              subtitle: const Text('Staff'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );
  }

  void _showExitMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1E293B),
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.apps, color: Colors.white, size: 24),
                const SizedBox(width: 12),
                const Text(
                  'Application Menu & Management',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(color: Colors.white24, height: 24),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: [
                _menuTile(ctx, Icons.inventory_2_outlined, 'Products', '/products'),
                _menuTile(ctx, Icons.label_outlined, 'Categories', '/categories'),
                _menuTile(ctx, Icons.people_outline, 'Customers', '/clients'),
                _menuTile(ctx, Icons.payments_outlined, 'Payments', '/payments'),
                _menuTile(ctx, Icons.receipt_long_outlined, 'Invoices', '/invoices'),
                _menuTile(ctx, Icons.settings_outlined, 'Settings', '/settings'),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(BuildContext context, IconData icon, String title, String route) {
    return Material(
      color: const Color(0xFF334155),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          context.go(route);
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: Colors.amberAccent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white38, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? hotkey;
  final int? badgeCount;
  final Color? indicatorColor;
  final bool isExit;
  final VoidCallback onTap;

  const _HeaderActionButton({
    required this.icon,
    required this.label,
    this.hotkey,
    this.badgeCount,
    this.indicatorColor,
    this.isExit = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isExit
        ? const Color(0xFF881337) // Deep red for Exit
        : const Color(0xFF37474F); // Slate gray touch tile matching Image 2
    final borderColor = isExit ? const Color(0xFFBE123C) : const Color(0xFF546E7A);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 84,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (hotkey != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(color: Colors.amber, width: 0.5),
                          ),
                          child: Text(
                            hotkey!,
                            style: const TextStyle(color: Colors.amber, fontSize: 8, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 3),
                      ],
                      Icon(icon, size: 16, color: isExit ? Colors.red[100] : const Color(0xFFECEFF1)),
                      if (indicatorColor != null) ...[
                        const SizedBox(width: 4),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(color: indicatorColor, shape: BoxShape.circle),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isExit ? Colors.white : const Color(0xFFECEFF1),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (badgeCount != null && badgeCount! > 0)
                Positioned(
                  top: 0,
                  right: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
