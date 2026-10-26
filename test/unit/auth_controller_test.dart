import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ali_pos_app/core/network/api_client.dart';
import 'package:ali_pos_app/features/auth/presentation/controllers/auth_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthController Unit Tests', () {
    late ApiClient apiClient;
    late AuthController authController;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      apiClient = ApiClient();
      authController = AuthController(apiClient);
      await authController.init();
    });

    tearDown(() {
      authController.dispose();
    });

    test('Initial Auth state is unauthenticated after initialization', () {
      expect(authController.state.isAuthenticated, isFalse);
      expect(authController.state.user, isNull);
      expect(authController.state.isInitialized, isTrue);
    });

    test('Login with system credentials succeeds (offline fallback)', () async {
      final success = await authController.login('ali-md@system.com', 'ali123456');
      expect(success, isTrue);
      expect(authController.state.isAuthenticated, isTrue);
      expect(authController.state.user?.email, equals('ali-md@system.com'));
      expect(authController.state.errorMessage, isNull);
    });

    test('Login with invalid credentials fails and sets error message', () async {
      final success = await authController.login('ali-md@system.com', 'wrongpassword');
      expect(success, isFalse);
      expect(authController.state.isAuthenticated, isFalse);
      expect(authController.state.errorMessage, isNotNull);
    });

    test('Logout clears authenticated session', () async {
      await authController.login('ali-md@system.com', 'ali123456');
      expect(authController.state.isAuthenticated, isTrue);

      await authController.logout();
      expect(authController.state.isAuthenticated, isFalse);
      expect(authController.state.user, isNull);
    });
  });
}
