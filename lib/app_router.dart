import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'features/auth/presentation/controllers/auth_controller.dart';
import 'features/auth/presentation/screens/login_screen.dart';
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

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen<AuthState>(
      authControllerProvider,
      (_, __) => notifyListeners(),
    );
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authControllerProvider);
    final isLoggingIn = state.matchedLocation == '/login';

    // Strictly enforce authentication guard:
    // Any screen access without active authenticated session is blocked and redirected to /login
    if (!authState.isInitialized || !authState.isAuthenticated) {
      return isLoggingIn ? null : '/login';
    }

    if (isLoggingIn) {
      return '/';
    }

    return null;
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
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
