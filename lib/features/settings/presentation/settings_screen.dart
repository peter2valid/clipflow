import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('App Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Dark Mode'),
            subtitle: const Text('Toggle between dark and light theme'),
            value: settings.isDarkMode,
            onChanged: (val) {
              settingsNotifier.updateSettings(settings.copyWith(isDarkMode: val));
            },
          ),
          ListTile(
            title: const Text('Default Split Mode'),
            trailing: DropdownButton<String>(
              value: settings.defaultSplitMode,
              items: ['duration', 'count', 'preset'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (val) {
                if (val != null) {
                  settingsNotifier.updateSettings(settings.copyWith(defaultSplitMode: val));
                }
              },
            ),
          ),
          ListTile(
            title: const Text('Default Clip Duration (s)'),
            trailing: DropdownButton<int>(
              value: settings.defaultClipDurationSeconds,
              items: [10, 15, 30, 60, 90].map((e) => DropdownMenuItem(value: e, child: Text('${e}s'))).toList(),
              onChanged: (val) {
                if (val != null) {
                  settingsNotifier.updateSettings(settings.copyWith(defaultClipDurationSeconds: val));
                }
              },
            ),
          ),
          ListTile(
            title: const Text('Export Quality'),
            trailing: DropdownButton<String>(
              value: settings.exportQuality,
              items: ['720p', '1080p', '4K'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (val) {
                if (val != null) {
                  settingsNotifier.updateSettings(settings.copyWith(exportQuality: val));
                }
              },
            ),
          ),
          SwitchListTile(
            title: const Text('Ask Platform After Share'),
            subtitle: const Text('Show popup to select platform after sharing a clip'),
            value: settings.askPlatformAfterShare,
            onChanged: (val) {
              settingsNotifier.updateSettings(settings.copyWith(askPlatformAfterShare: val));
            },
          ),
          SwitchListTile(
            title: const Text('Auto-Generate Thumbnails'),
            subtitle: const Text('Generate thumbnails for clips automatically'),
            value: settings.autoGenerateThumbnails,
            onChanged: (val) {
              settingsNotifier.updateSettings(settings.copyWith(autoGenerateThumbnails: val));
            },
          ),
        ],
      ),
    );
  }
}
