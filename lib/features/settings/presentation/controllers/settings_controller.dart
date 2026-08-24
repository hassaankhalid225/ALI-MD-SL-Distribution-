import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/isar_service.dart';
import '../../data/models/app_settings_model.dart';

class SettingsNotifier extends StateNotifier<AppSettings> {
  final Ref ref;

  SettingsNotifier(this.ref) : super(AppSettings()) {
    _loadSettings();
  }

  void _loadSettings() {
    final db = ref.read(dbServiceProvider);
    state = db.getSettings();
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    final db = ref.read(dbServiceProvider);
    await db.updateSettings(newSettings);
    state = newSettings;
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier(ref);
});
