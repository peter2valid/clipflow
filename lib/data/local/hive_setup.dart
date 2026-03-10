import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/models/project.dart';
import '../../domain/models/clip.dart';
import '../../domain/models/app_settings.dart';

class HiveSetup {
  static const String projectsBoxName = 'projects';
  static const String clipsBoxName = 'clips';
  static const String settingsBoxName = 'settings';

  static Future<void> init() async {
    await Hive.initFlutter();
    
    // Register Adapters
    Hive.registerAdapter(ProjectAdapter());
    Hive.registerAdapter(ShareEntryAdapter());
    Hive.registerAdapter(ClipModelAdapter());
    Hive.registerAdapter(AppSettingsAdapter());

    // Open Boxes
    await Hive.openBox<Project>(projectsBoxName);
    await Hive.openBox<ClipModel>(clipsBoxName);
    
    try {
      await Hive.openBox<AppSettings>(settingsBoxName);
    } catch (e) {
      debugPrint('Error opening settings box, clearing: $e');
      await Hive.deleteBoxFromDisk(settingsBoxName);
      await Hive.openBox<AppSettings>(settingsBoxName);
    }
    
    // Create default settings if not exists
    final settingsBox = Hive.box<AppSettings>(settingsBoxName);
    if (settingsBox.isEmpty) {
      await settingsBox.put('app_settings', AppSettings());
    }
  }

  static Box<Project> get projectsBox => Hive.box<Project>(projectsBoxName);
  static Box<ClipModel> get clipsBox => Hive.box<ClipModel>(clipsBoxName);
  static Box<AppSettings> get settingsBox => Hive.box<AppSettings>(settingsBoxName);
}
