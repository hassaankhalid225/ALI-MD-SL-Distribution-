import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'features/billing/presentation/screens/invoice_history_screen.dart';
import 'features/billing/presentation/screens/tickets_screen.dart';
import 'features/client/presentation/screens/client_management_screen.dart';
import 'features/pos/presentation/screens/pos_dashboard_screen.dart';
import 'features/product/presentation/screens/category_management_screen.dart';
import 'features/product/presentation/screens/product_management_screen.dart';
import 'features/client/presentation/screens/payment_management_screen.dart';
import 'features/settings/presentation/screens/settings_screen.dart';
import 'shared_navigation/app_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>();

/// App router. No authentication: the app opens directly on the POS dashboard.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    routes: [
      // Old login URL (bookmarks / browser history) now opens the dashboard directly
      GoRoute(
        path: '/login',
        redirect: (context, state) => '/',
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const PosDashboardScreen(),
          ),
          GoRoute(
            path: '/products',
            builder: (context, state) => const ProductManagementScreen(),
          ),
          GoRoute(
            path: '/categories',
            builder: (context, state) => const CategoryManagementScreen(),
          ),
          GoRoute(
            path: '/clients',
            builder: (context, state) => const ClientManagementScreen(),
          ),
          GoRoute(
            path: '/payments',
            builder: (context, state) => const PaymentManagementScreen(),
          ),
          GoRoute(
            path: '/invoices',
            builder: (context, state) => const InvoiceHistoryScreen(),
          ),
          GoRoute(
            path: '/tickets',
            builder: (context, state) => const TicketsScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
