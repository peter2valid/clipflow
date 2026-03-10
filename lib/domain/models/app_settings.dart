import 'package:hive/hive.dart';

class AppSettings {
  bool isDarkMode;
  String defaultSplitMode;
  int defaultClipDurationSeconds;
  String exportQuality;
  bool askPlatformAfterShare;
  bool autoGenerateThumbnails;

  AppSettings({
    this.isDarkMode = true,
    this.defaultSplitMode = 'duration',
    this.defaultClipDurationSeconds = 15,
    this.exportQuality = '1080p',
    this.askPlatformAfterShare = true,
    this.autoGenerateThumbnails = true,
  });

  AppSettings copyWith({
    bool? isDarkMode,
    String? defaultSplitMode,
    int? defaultClipDurationSeconds,
    String? exportQuality,
    bool? askPlatformAfterShare,
    bool? autoGenerateThumbnails,
  }) {
    return AppSettings(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      defaultSplitMode: defaultSplitMode ?? this.defaultSplitMode,
      defaultClipDurationSeconds:
          defaultClipDurationSeconds ?? this.defaultClipDurationSeconds,
      exportQuality: exportQuality ?? this.exportQuality,
      askPlatformAfterShare:
          askPlatformAfterShare ?? this.askPlatformAfterShare,
      autoGenerateThumbnails:
          autoGenerateThumbnails ?? this.autoGenerateThumbnails,
    );
  }
}

class AppSettingsAdapter extends TypeAdapter<AppSettings> {
  @override
  final int typeId = 4;

  @override
  AppSettings read(BinaryReader reader) {
    final fieldsCount = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < fieldsCount; i++) reader.readByte(): reader.read(),
    };
    return AppSettings(
      exportQuality: fields[0] as String? ?? '1080p',
      defaultClipDurationSeconds: fields[1] as int? ?? 15,
      autoGenerateThumbnails: fields[2] as bool? ?? true,
      isDarkMode: fields[3] as bool? ?? true,
      defaultSplitMode: fields[4] as String? ?? 'duration',
      askPlatformAfterShare: fields[5] as bool? ?? true,
    );
  }

  @override
  void write(BinaryWriter writer, AppSettings obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.exportQuality)
      ..writeByte(1)
      ..write(obj.defaultClipDurationSeconds)
      ..writeByte(2)
      ..write(obj.autoGenerateThumbnails)
      ..writeByte(3)
      ..write(obj.isDarkMode)
      ..writeByte(4)
      ..write(obj.defaultSplitMode)
      ..writeByte(5)
      ..write(obj.askPlatformAfterShare);
  }
}
