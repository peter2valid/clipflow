import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class Project {
  String id;
  String name;
  String description;
  String sourceVideoPath;
  int totalDurationMs;
  String thumbnailPath;
  int clipCount;
  Map<String, dynamic> splitSettings;
  DateTime createdAt;
  DateTime updatedAt;

  Project({
    String? id,
    required this.name,
    this.description = '',
    required this.sourceVideoPath,
    this.totalDurationMs = 0,
    this.thumbnailPath = '',
    this.clipCount = 0,
    Map<String, dynamic>? splitSettings,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        splitSettings = splitSettings ?? {},
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Project copyWith({
    String? name,
    String? description,
    String? sourceVideoPath,
    int? totalDurationMs,
    String? thumbnailPath,
    int? clipCount,
    Map<String, dynamic>? splitSettings,
    DateTime? updatedAt,
  }) {
    return Project(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      sourceVideoPath: sourceVideoPath ?? this.sourceVideoPath,
      totalDurationMs: totalDurationMs ?? this.totalDurationMs,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      clipCount: clipCount ?? this.clipCount,
      splitSettings: splitSettings ?? this.splitSettings,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

class ProjectAdapter extends TypeAdapter<Project> {
  @override
  final int typeId = 1;

  @override
  Project read(BinaryReader reader) {
    final fieldsCount = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < fieldsCount; i++) reader.readByte(): reader.read(),
    };
    return Project(
      id: fields[0] as String,
      name: fields[1] as String,
      description: fields[2] as String? ?? '',
      sourceVideoPath: fields[3] as String,
      totalDurationMs: fields[4] as int,
      thumbnailPath: fields[5] as String,
      clipCount: fields[6] as int,
      createdAt: fields[7] as DateTime,
      updatedAt: fields[8] as DateTime,
      splitSettings: (fields[9] as Map?)?.cast<String, dynamic>() ?? {},
    );
  }

  @override
  void write(BinaryWriter writer, Project obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.sourceVideoPath)
      ..writeByte(4)
      ..write(obj.totalDurationMs)
      ..writeByte(5)
      ..write(obj.thumbnailPath)
      ..writeByte(6)
      ..write(obj.clipCount)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.updatedAt)
      ..writeByte(9)
      ..write(obj.splitSettings);
  }
}
