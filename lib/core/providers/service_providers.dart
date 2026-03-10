import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/local_file_service.dart';
import '../../data/services/ffmpeg_service.dart';
import '../../data/services/share_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/repositories/local_project_repository.dart';
import '../../data/repositories/local_clip_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/clip_repository.dart';

/// Provides the singleton instance of LocalFileService
final fileServiceProvider = Provider<LocalFileService>((ref) {
  return LocalFileService();
});

/// Provides the FfmpegService which depends on LocalFileService
final ffmpegServiceProvider = Provider<FfmpegService>((ref) {
  final fileService = ref.watch(fileServiceProvider);
  return FfmpegService(fileService);
});

/// Provides the ProjectRepository backed by Hive
final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return LocalProjectRepository();
});

/// Provides the ClipRepository backed by Hive
final clipRepositoryProvider = Provider<ClipRepository>((ref) {
  return LocalClipRepository();
});

/// A StreamProvider to watch all projects in the Hive box cleanly
final projectsStreamProvider = StreamProvider<List<dynamic>>((ref) {
  final repo = ref.watch(projectRepositoryProvider);
  return repo.watchProjects();
});

final shareServiceProvider = Provider<ShareService>((ref) {
  return ShareService(ref.watch(clipRepositoryProvider));
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
