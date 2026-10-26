import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../core/extensions/build_context_extensions.dart';
import '../core/localization/app_localizations.dart';
import '../core/widgets/app_reload_button.dart';
import '../features/settings/presentation/controllers/settings_controller.dart';
import '../features/billing/presentation/controllers/invoice_history_controller.dart';
import '../features/auth/presentation/controllers/auth_controller.dart';

class AppShell extends ConsumerWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.logout_rounded, color: AppColors.destructive, size: 22),
            const SizedBox(width: 8),
            Text(ref.tr('logout')),
          ],
        ),
        content: Text(ref.tr('logout_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ref.tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructive,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authControllerProvider.notifier).logout();
            },
            child: Text(ref.tr('confirm')),
          ),
        ],
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/products')) return 1;
    if (location.startsWith('/categories')) return 2;
    if (location.startsWith('/clients')) return 3;
    if (location.startsWith('/payments')) return 4;
    if (location.startsWith('/invoices')) return 5;
    if (location.startsWith('/tickets')) return 6;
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
      case 6:
        context.go('/tickets');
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
            const AppReloadButton.compact(),
            IconButton(
              icon: Text(
                settings.languageCode == 'es' ? 'ES' : 'EN',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: () {
                final nextLang = settings.languageCode == 'es' ? 'en' : 'es';
                ref.read(settingsProvider.notifier).updateSettings(
                  settings.copyWith(languageCode: nextLang),
                );
              },
              tooltip: 'Switch Language',
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined, size: 20),
              onPressed: () => context.go('/settings'),
              tooltip: ref.tr('settings'),
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded, size: 20, color: AppColors.destructive),
              onPressed: () => _showLogoutDialog(context, ref),
              tooltip: ref.tr('logout'),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: border),
          ),
        ),
        body: child,
        bottomNavigationBar: NavigationBar(
          indicatorColor: const Color(0xFFF6CA38),
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _onDestinationSelected(context, index),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.grid_view),
              label: 'POS',
            ),
            NavigationDestination(
              icon: const Icon(Icons.inventory_2_outlined),
              label: ref.tr('products'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.label_outlined),
              label: ref.tr('categories'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.people_outline),
              label: ref.tr('customers'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.payments_outlined),
              label: ref.tr('payments'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              label: ref.tr('invoices'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.confirmation_number_outlined),
              label: ref.tr('tickets'),
            ),
          ],
        ),
      );
    }

    // Desktop / Wide screen layout (>= 800px width)
    return Scaffold(
      body: Column(
        children: [
          // TOP NAVIGATION BAR (Replaces the vertical sidebar as requested)
          Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: railBg,
              border: Border(bottom: BorderSide(color: border, width: 1.0)),
            ),
            child: Row(
              children: [
                // Shop Logo & Name
                InkWell(
                  onTap: () => context.go('/'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6CA38),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFD97706), width: 1.0),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF6CA38).withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.storefront_outlined,
                            size: 20,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          settings.shopName,
                          style: AppTypography.heading(textPrimary).copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                VerticalDivider(width: 1, indent: 12, endIndent: 12, color: border),
                const SizedBox(width: 12),

                // Navigation Tabs
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildDesktopNavItem(
                          icon: Icons.grid_view,
                          label: ref.tr('pos_dashboard'),
                          isSelected: selectedIndex == 0,
                          onTap: () => _onDestinationSelected(context, 0),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 6),
                        _buildDesktopNavItem(
                          icon: Icons.inventory_2_outlined,
                          label: ref.tr('products'),
                          isSelected: selectedIndex == 1,
                          onTap: () => _onDestinationSelected(context, 1),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 6),
                        _buildDesktopNavItem(
                          icon: Icons.label_outlined,
                          label: ref.tr('categories'),
                          isSelected: selectedIndex == 2,
                          onTap: () => _onDestinationSelected(context, 2),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 6),
                        _buildDesktopNavItem(
                          icon: Icons.people_outline,
                          label: ref.tr('customers'),
                          isSelected: selectedIndex == 3,
                          onTap: () => _onDestinationSelected(context, 3),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 6),
                        _buildDesktopNavItem(
                          icon: Icons.payments_outlined,
                          label: ref.tr('payments'),
                          isSelected: selectedIndex == 4,
                          onTap: () => _onDestinationSelected(context, 4),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 6),
                        _buildDesktopNavItem(
                          icon: Icons.receipt_long_outlined,
                          label: ref.tr('invoices'),
                          badgeCount: ref.watch(pendingInvoicesCountProvider),
                          isSelected: selectedIndex == 5,
                          onTap: () => _onDestinationSelected(context, 5),
                          isDark: isDark,
                        ),
                        const SizedBox(width: 6),
                        _buildDesktopNavItem(
                          icon: Icons.confirmation_number_outlined,
                          label: ref.tr('tickets'),
                          isSelected: selectedIndex == 6,
                          onTap: () => _onDestinationSelected(context, 6),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                ),

                // Reloader Button
                const AppReloadButton.compact(),
                const SizedBox(width: 8),

                // Language Switcher Quick Pill (ES / EN)
                InkWell(
                  onTap: () {
                    final nextLang = settings.languageCode == 'es' ? 'en' : 'es';
                    ref.read(settingsProvider.notifier).updateSettings(
                      settings.copyWith(languageCode: nextLang),
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: settings.languageCode == 'es'
                          ? const Color(0xFFDC2626).withValues(alpha: 0.12)
                          : const Color(0xFF2563EB).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: settings.languageCode == 'es' ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.language,
                          size: 15,
                          color: settings.languageCode == 'es' ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          settings.languageCode == 'es' ? 'ESPAÑOL' : 'ENGLISH',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: settings.languageCode == 'es' ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Theme Mode Quick Toggle (Light / Dark)
                IconButton(
                  icon: Icon(
                    isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    size: 19,
                    color: isDark ? Colors.amber : textPrimary,
                  ),
                  tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                  onPressed: () {
                    final nextMode = isDark ? 'light' : 'dark';
                    ref.read(settingsProvider.notifier).updateSettings(
                      settings.copyWith(themeMode: nextMode),
                    );
                  },
                ),
                const SizedBox(width: 4),

                // Settings Button
                InkWell(
                  onTap: () => context.go('/settings'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.settings_outlined, size: 18, color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                        const SizedBox(width: 6),
                        Text(
                          ref.tr('settings'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                VerticalDivider(width: 1, indent: 14, endIndent: 14, color: border),
                const SizedBox(width: 8),

                // User Profile Badge & Logout
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF6CA38),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.person,
                            size: 15,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ref.watch(authControllerProvider).user?.email ?? 'ali-md@system.com',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () => _showLogoutDialog(context, ref),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(2.0),
                          child: Tooltip(
                            message: ref.tr('logout'),
                            child: const Icon(
                              Icons.logout_rounded,
                              size: 16,
                              color: AppColors.destructive,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Page Content
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildDesktopNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    int? badgeCount,
  }) {
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final onPrimary = isDark ? AppColors.darkOnPrimary : AppColors.lightOnPrimary;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1E293B);
    final textMuted = isDark ? AppColors.darkTextMuted : const Color(0xFF64748B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      hoverColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, width: 1.0)
              : Border.all(color: Colors.transparent, width: 1.0),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? onPrimary : textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? onPrimary : textPrimary,
              ),
            ),
            if (badgeCount != null && badgeCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6CA38),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFD97706), width: 0.8),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
