import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii_shadows.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../client/presentation/controllers/client_controller.dart';
import '../../../client/presentation/widgets/register_client_dialog.dart';
import '../controllers/pos_controller.dart';
import 'client_history_dialog.dart';
import 'pending_sales_dialog.dart';

class ClientSelectorHeader extends ConsumerStatefulWidget {
  const ClientSelectorHeader({super.key});

  @override
  ConsumerState<ClientSelectorHeader> createState() => _ClientSelectorHeaderState();
}

class _ClientSelectorHeaderState extends ConsumerState<ClientSelectorHeader> {
  final _searchController = TextEditingController();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        _showOverlay();
      } else {
        // Delayed hide so tap selection registers
        Future.delayed(const Duration(milliseconds: 200), () {
          _hideOverlay();
        });
      }
    });
  }

  @override
  void dispose() {
    _hideOverlay();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _showOverlay() {
    _hideOverlay();
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: renderBox.size.width - 48, // minus register button width
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 48),
          child: Material(
            elevation: 4,
            borderRadius: AppRadiiShadows.borderRadiusMd,
            color: context.isDarkMode ? AppColors.darkCard : AppColors.lightCard,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: AppRadiiShadows.borderRadiusMd,
                border: Border.all(
                  color: context.isDarkMode ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              constraints: const BoxConstraints(maxHeight: 200),
              child: Consumer(
                builder: (context, ref, child) {
                  final results = ref.watch(clientSearchResultsProvider);
                  if (results.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'No matching customers found',
                        style: AppTypography.caption(
                          context.isDarkMode ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: results.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: context.isDarkMode ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                    itemBuilder: (context, index) {
                      final client = results[index];

                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        title: Row(
                          children: [
                            Text(
                              client.name,
                              style: AppTypography.body(
                                context.isDarkMode ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ).copyWith(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const Spacer(),
                            Text(
                              client.phoneNumber,
                              style: AppTypography.mono(
                                context.isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (client.shopName != null && client.shopName!.isNotEmpty)
                              Text(
                                client.shopName!,
                                style: AppTypography.caption(
                                  context.isDarkMode ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (client.fullAddress.isNotEmpty)
                              Text(
                                client.fullAddress,
                                style: AppTypography.caption(
                                  context.isDarkMode ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                ).copyWith(fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if ((client.cnic ?? '').isNotEmpty)
                                  Text(
                                    'NIE/NIF: ${client.cnic}',
                                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                                  )
                                else
                                  Text(
                                    '{client.city.isEmpty ? "" : client.city}',
                                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.blueAccent,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'Asignar Cliente a Venta',
                                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () {
                          ref.read(posControllerProvider.notifier).selectClient(client);
                          _searchController.clear();
                          ref.read(clientSearchQueryProvider.notifier).state = '';
                          _focusNode.unfocus();
                          _hideOverlay();
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    final posState = ref.watch(posControllerProvider);
    final selectedClient = posState.selectedClient;
    final isDark = context.isDarkMode;

    if (selectedClient != null) {
      // Show "Selected Client" Banner
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
          borderRadius: AppRadiiShadows.borderRadiusMd,
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Row(
          children: [
            Icon(Icons.person_outline, size: 18, color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedClient.name,
                    style: AppTypography.body(isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary).copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${selectedClient.phoneNumber} \u00b7 ${selectedClient.fullAddress}',
                    style: AppTypography.caption(isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.history, size: 18),
              onPressed: () {
                ClientHistoryDialog.show(context, selectedClient);
              },
              tooltip: 'Historial de Pedidos',
            ),
            IconButton(
              icon: const Icon(Icons.inbox_outlined, size: 18, color: Colors.amber),
              onPressed: () {
                PendingSalesDialog.show(context);
              },
              tooltip: 'Ventas Pendientes',
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 16),
              onPressed: () {
                ref.read(posControllerProvider.notifier).removeSelectedClient();
              },
              tooltip: 'Clear customer',
            ),
          ],
        ),
      );
    }

    // Search & Register Input Header
    return CompositedTransformTarget(
      link: _layerLink,
      child: Row(
        children: [
          Expanded(
            child:             AppTextField(
              hintText: 'Buscar por NIE/NIF, telefono o nombre...',
              controller: _searchController,
              prefixIcon: const Icon(Icons.search, size: 16),
              onChanged: (val) {
                ref.read(clientSearchQueryProvider.notifier).state = val;
                _showOverlay();
              },
            ),
          ),
          const SizedBox(width: 8),
          AppButton.icon(
            icon: const Icon(Icons.inbox_outlined, size: 18),
            onPressed: () => PendingSalesDialog.show(context),
          ),
          const SizedBox(width: 8),
          AppButton.icon(
            icon: const Icon(Icons.person_add_outlined, size: 18),
            onPressed: () => RegisterClientDialog.show(context),
          ),
        ],
      ),
    );
  }
}
