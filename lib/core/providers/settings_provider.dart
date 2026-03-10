import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/hive_setup.dart';
import '../../domain/models/app_settings.dart';

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(() {
  return SettingsNotifier();
});

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return HiveSetup.settingsBox.get('app_settings') ?? AppSettings();
  }

  void updateSettings(AppSettings newSettings) {
    state = newSettings;
    HiveSetup.settingsBox.put('app_settings', newSettings);
  }
}
