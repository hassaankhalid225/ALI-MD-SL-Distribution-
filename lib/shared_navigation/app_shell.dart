import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../core/extensions/build_context_extensions.dart';
import '../features/settings/presentation/controllers/settings_controller.dart';

class AppShell extends ConsumerWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/products')) return 1;
    if (location.startsWith('/categories')) return 2;
    if (location.startsWith('/clients')) return 3;
    if (location.startsWith('/payments')) return 4;
    if (location.startsWith('/invoices')) return 5;
    return 0;
  }

  void _onDestinationSelected(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/products');
        break;
      case 2:
        context.go('/categories');
        break;
      case 3:
        context.go('/clients');
        break;
      case 4:
        context.go('/payments');
        break;
      case 5:
        context.go('/invoices');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = _calculateSelectedIndex(context);
    final settings = ref.watch(settingsProvider);
    final isDark = context.isDarkMode;
    final screenWidth = context.screenWidth;

    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final railBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    // Mobile / Narrow screen layout (< 800px width)
    if (screenWidth < 800) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: railBg,
          elevation: 0,
          title: Row(
            children: [
              const Icon(Icons.storefront_outlined, size: 20),
              const SizedBox(width: 8),
              Text(
                settings.shopName,
                style: AppTypography.heading(textPrimary).copyWith(fontSize: 16),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined, size: 20),
              onPressed: () => context.go('/settings'),
              tooltip: 'Settings',
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: border),
          ),
        ),
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _onDestinationSelected(context, index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view),
              label: 'POS',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              label: 'Products',
            ),
            NavigationDestination(
              icon: Icon(Icons.label_outlined),
              label: 'Categories',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              label: 'Customers',
            ),
            NavigationDestination(
              icon: Icon(Icons.payments_outlined),
              label: 'Payments',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'Invoices',
            ),
          ],
        ),
      );
    }

    // Desktop / Wide screen layout (>= 800px width)
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            backgroundColor: railBg,
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) => _onDestinationSelected(context, index),
            extended: screenWidth >= 1100,
            minExtendedWidth: 180,
            leading: Column(
              children: [
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.storefront_outlined, size: 24),
                    if (screenWidth >= 1100) ...[
                      const SizedBox(width: 10),
                      Text(
                        settings.shopName,
                        style: AppTypography.heading(textPrimary).copyWith(fontSize: 16),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => context.go('/settings'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.settings_outlined, size: 16, color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                        if (screenWidth >= 1100) ...[
                          const SizedBox(width: 6),
                          Text(
                            'Settings',
                            style: AppTypography.caption(isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Divider(height: 1, color: border),
              ],
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.grid_view),
                label: Text('POS Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.inventory_2_outlined),
                label: Text('Products'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.label_outlined),
                label: Text('Categories'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people_outline),
                label: Text('Customers'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.payments_outlined),
                label: Text('Payments'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.receipt_long_outlined),
                label: Text('Invoices'),
              ),
            ],
          ),
          VerticalDivider(thickness: 1, width: 1, color: border),
          Expanded(child: child),
        ],
      ),
    );
  }
}
