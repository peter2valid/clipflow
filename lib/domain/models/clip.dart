import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class ShareEntry {
  final String platform;
  final DateTime sharedAt;

  ShareEntry({required this.platform, required this.sharedAt});
}

class ClipModel {
  String id;
  String projectId;
  int clipIndex;
  String localVideoPath;
  String thumbnailPath;
  int durationMs;
  int startTimeMs;
  int endTimeMs;
  String title;
  String caption;
  List<String> hashtags;
  String notes;
  String status;
  String shareStatus;
  List<String> sharedPlatforms;
  List<ShareEntry> shareHistory;
  int shareCount;
  bool isFavorite;
  DateTime? scheduledDate;
  DateTime? postedDate;
  DateTime createdAt;
  DateTime updatedAt;
  int views;
  int likes;
  int comments;
  int shares;
  int saves;

  ClipModel({
    String? id,
    required this.projectId,
    required this.clipIndex,
    this.localVideoPath = '',
    this.thumbnailPath = '',
    this.durationMs = 0,
    this.startTimeMs = 0,
    this.endTimeMs = 0,
    this.title = '',
    this.caption = '',
    this.hashtags = const [],
    this.notes = '',
    this.status = 'draft',
    this.shareStatus = 'notShared',
    this.sharedPlatforms = const [],
    this.shareHistory = const [],
    this.shareCount = 0,
    this.isFavorite = false,
    this.scheduledDate,
    this.postedDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.views = 0,
    this.likes = 0,
    this.comments = 0,
    this.shares = 0,
    this.saves = 0,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  ClipModel copyWith({
    String? projectId,
    int? clipIndex,
    String? localVideoPath,
    String? thumbnailPath,
    int? durationMs,
    int? startTimeMs,
    int? endTimeMs,
    String? title,
    String? caption,
    List<String>? hashtags,
    String? notes,
    String? status,
    String? shareStatus,
    List<String>? sharedPlatforms,
    List<ShareEntry>? shareHistory,
    int? shareCount,
    bool? isFavorite,
    DateTime? scheduledDate,
    DateTime? postedDate,
    DateTime? updatedAt,
    int? views,
    int? likes,
    int? comments,
    int? shares,
    int? saves,
  }) {
    return ClipModel(
      id: id,
      projectId: projectId ?? this.projectId,
      clipIndex: clipIndex ?? this.clipIndex,
      localVideoPath: localVideoPath ?? this.localVideoPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      durationMs: durationMs ?? this.durationMs,
      startTimeMs: startTimeMs ?? this.startTimeMs,
      endTimeMs: endTimeMs ?? this.endTimeMs,
      title: title ?? this.title,
      caption: caption ?? this.caption,
      hashtags: hashtags ?? this.hashtags,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      shareStatus: shareStatus ?? this.shareStatus,
      sharedPlatforms: sharedPlatforms ?? this.sharedPlatforms,
      shareHistory: shareHistory ?? this.shareHistory,
      shareCount: shareCount ?? this.shareCount,
      isFavorite: isFavorite ?? this.isFavorite,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      postedDate: postedDate ?? this.postedDate,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      views: views ?? this.views,
      likes: likes ?? this.likes,
      comments: comments ?? this.comments,
      shares: shares ?? this.shares,
      saves: saves ?? this.saves,
    );
  }
}

class ShareEntryAdapter extends TypeAdapter<ShareEntry> {
  @override
  final int typeId = 3;

  @override
  ShareEntry read(BinaryReader reader) {
    final fieldsCount = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < fieldsCount; i++) reader.readByte(): reader.read(),
    };
    return ShareEntry(
      platform: fields[0] as String,
      sharedAt: fields[1] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ShareEntry obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.platform)
      ..writeByte(1)
      ..write(obj.sharedAt);
  }
}

class ClipModelAdapter extends TypeAdapter<ClipModel> {
  @override
  final int typeId = 2;

  @override
  ClipModel read(BinaryReader reader) {
    final fieldsCount = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < fieldsCount; i++) reader.readByte(): reader.read(),
    };
    return ClipModel(
      id: fields[0] as String,
      projectId: fields[1] as String,
      clipIndex: fields[2] as int,
      localVideoPath: fields[3] as String,
      thumbnailPath: fields[4] as String,
      durationMs: fields[5] as int,
      startTimeMs: fields[6] as int,
      endTimeMs: fields[7] as int,
      title: fields[8] as String,
      caption: fields[9] as String,
      hashtags: (fields[10] as List?)?.cast<String>() ?? const [],
      notes: fields[11] as String,
      status: fields[12] as String,
      shareStatus: fields[13] as String,
      sharedPlatforms: (fields[14] as List?)?.cast<String>() ?? const [],
      shareCount: fields[15] as int,
      isFavorite: fields[16] as bool,
      scheduledDate: fields[17] as DateTime?,
      postedDate: fields[18] as DateTime?,
      createdAt: fields[19] as DateTime,
      updatedAt: fields[20] as DateTime,
      views: fields[21] as int,
      likes: fields[22] as int,
      comments: fields[23] as int,
      shares: fields[24] as int,
      saves: fields[25] as int? ?? 0,
      shareHistory: (fields[26] as List?)?.cast<ShareEntry>() ?? const [],
    );
  }

  @override
  void write(BinaryWriter writer, ClipModel obj) {
    writer
      ..writeByte(27)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.projectId)
      ..writeByte(2)
      ..write(obj.clipIndex)
      ..writeByte(3)
      ..write(obj.localVideoPath)
      ..writeByte(4)
      ..write(obj.thumbnailPath)
      ..writeByte(5)
      ..write(obj.durationMs)
      ..writeByte(6)
      ..write(obj.startTimeMs)
      ..writeByte(7)
      ..write(obj.endTimeMs)
      ..writeByte(8)
      ..write(obj.title)
      ..writeByte(9)
      ..write(obj.caption)
      ..writeByte(10)
      ..write(obj.hashtags)
      ..writeByte(11)
      ..write(obj.notes)
      ..writeByte(12)
      ..write(obj.status)
      ..writeByte(13)
      ..write(obj.shareStatus)
      ..writeByte(14)
      ..write(obj.sharedPlatforms)
      ..writeByte(15)
      ..write(obj.shareCount)
      ..writeByte(16)
      ..write(obj.isFavorite)
      ..writeByte(17)
      ..write(obj.scheduledDate)
      ..writeByte(18)
      ..write(obj.postedDate)
      ..writeByte(19)
      ..write(obj.createdAt)
      ..writeByte(20)
      ..write(obj.updatedAt)
      ..writeByte(21)
      ..write(obj.views)
      ..writeByte(22)
      ..write(obj.likes)
      ..writeByte(23)
      ..write(obj.comments)
      ..writeByte(24)
      ..write(obj.shares)
      ..writeByte(25)
      ..write(obj.saves)
      ..writeByte(26)
      ..write(obj.shareHistory);
  }
}
