import 'package:flutter/foundation.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/return_code.dart';
import 'package:uuid/uuid.dart';
import 'local_file_service.dart';
import '../../domain/models/clip.dart';

class FfmpegService {
  final LocalFileService _fileService;

  FfmpegService(this._fileService);

  /// Get comprehensive metadata of a video file
  Future<Map<String, dynamic>> getVideoMetadata(String filePath) async {
    try {
      final session = await FFprobeKit.getMediaInformation(filePath);
      final info = session.getMediaInformation();
      if (info != null) {
        final durationStr = info.getDuration();
        final sizeStr = info.getSize();
        
        int durationMs = 0;
        if (durationStr != null) {
          durationMs = (double.parse(durationStr) * 1000).toInt();
        }

        int sizeBytes = 0;
        if (sizeStr != null) {
          sizeBytes = int.tryParse(sizeStr) ?? 0;
        }

        int width = 0;
        int height = 0;
        String orientation = 'Landscape';

        final streams = info.getStreams();
        if (streams.isNotEmpty) {
          for (final stream in streams) {
            if (stream.getType() == 'video') {
              width = stream.getWidth() ?? 0;
              height = stream.getHeight() ?? 0;
              
              // Basic orientation check based on dimensions
              if (height > width) {
                orientation = 'Portrait';
              } else if (width == height) {
                orientation = 'Square';
              }
              break;
            }
          }
        }

        return {
          'durationMs': durationMs,
          'sizeBytes': sizeBytes,
          'width': width,
          'height': height,
          'orientation': orientation,
        };
      }
    } catch (e) {
      debugPrint('Error getting video metadata: $e');
    }
    return {};
  }

  /// Get the duration of a video file in milliseconds
  Future<int> getVideoDurationMs(String filePath) async {
    try {
      final session = await FFprobeKit.getMediaInformation(filePath);
      final info = session.getMediaInformation();
      if (info != null) {
        final durationStr = info.getDuration();
        if (durationStr != null) {
          final doubleDuration = double.parse(durationStr);
          return (doubleDuration * 1000).toInt();
        }
      }
    } catch (e) {
      debugPrint('Error getting video duration: $e');
    }
    return 0; // Fallback
  }

  /// Generate a thumbnail for a given video at a specific time (ms)
  Future<String?> generateThumbnail(String videoPath, String projectId, String clipId, int timeMs) async {
    try {
      final thumbnailsDir = await _fileService.getProjectThumbnailsDir(projectId);
      final outputPath = '$thumbnailsDir/thumb_$clipId.jpg';
      final timeSeconds = timeMs / 1000.0;
      
      // FFMPEG command to extract 1 frame at specific time
      final command = '-y -ss $timeSeconds -i "$videoPath" -vframes 1 -q:v 2 "$outputPath"';
      
      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();
      
      if (ReturnCode.isSuccess(returnCode)) {
        return outputPath;
      }
    } catch (e) {
      debugPrint('Error generating thumbnail: $e');
    }
    return null;
  }

  /// Split a video into multiple clips based on either [numberOfClips] or [clipDurationMs].
  /// Yields progress as a double (0.0 to 1.0) for the UI.
  Stream<double> processSplitIntoClips({
    required String sourceVideoPath,
    required String projectId,
    required int totalDurationMs,
    int? numberOfClips,
    int? clipDurationMs,
    int overlapSeconds = 0,
    bool skipSmallLastSegment = false,
    required Function(ClipModel) onClipGenerated,
  }) async* {
    if (numberOfClips == null && clipDurationMs == null) return;
    
    int actualNumberOfClips;
    int actualClipDurationMs;

    if (clipDurationMs != null && clipDurationMs > 0) {
      actualClipDurationMs = clipDurationMs;
      actualNumberOfClips = (totalDurationMs / actualClipDurationMs).ceil();
    } else if (numberOfClips != null && numberOfClips > 0) {
      actualNumberOfClips = numberOfClips;
      actualClipDurationMs = totalDurationMs ~/ actualNumberOfClips;
    } else {
      return;
    }

    final overlapMs = overlapSeconds * 1000;
    final clipsDir = await _fileService.getProjectClipsDir(projectId);

    // Recalculate number of clips if overlap is used (since we advance by less than full duration)
    int currentStartTimeMs = 0;
    int clipIndex = 0;

    while (currentStartTimeMs < totalDurationMs) {
      int endTimeMs = currentStartTimeMs + actualClipDurationMs;
      
      // Handle the last clip
      bool isLast = false;
      if (endTimeMs >= totalDurationMs) {
        endTimeMs = totalDurationMs;
        isLast = true;
      }
      
      int durationMs = endTimeMs - currentStartTimeMs;
      
      // Check for skip small last segment
      if (isLast && skipSmallLastSegment && durationMs < 3000 && clipIndex > 0) {
        break; // skip this tiny segment
      }

      if (durationMs <= 0) break;
      
      final startTimeSec = currentStartTimeMs / 1000.0;
      final durationSec = durationMs / 1000.0;
      
      final clipId = const Uuid().v4();
      final outputPath = '$clipsDir/clip_$clipId.mp4';
      
      // Fast trim without re-encoding to preserve quality and speed.
      final command = '-y -ss $startTimeSec -i "$sourceVideoPath" -t $durationSec -c copy "$outputPath"';
      
      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();
      
      if (ReturnCode.isSuccess(returnCode)) {
        // Generate a thumbnail from the middle of this new clip
        final thumbPath = await generateThumbnail(outputPath, projectId, clipId, durationMs ~/ 2);
        
        final newClip = ClipModel(
          id: clipId,
          projectId: projectId,
          clipIndex: clipIndex,
          localVideoPath: outputPath,
          thumbnailPath: thumbPath ?? '',
          durationMs: durationMs,
          startTimeMs: currentStartTimeMs,
          endTimeMs: endTimeMs,
          status: 'ready',
        );
        
        onClipGenerated(newClip);
      }
      
      clipIndex++;
      yield (currentStartTimeMs / totalDurationMs).clamp(0.0, 1.0);

      if (isLast) break;

      // Advance by clip duration minus overlap
      currentStartTimeMs += actualClipDurationMs - overlapMs;
      // Safety check to prevent infinite loop if overlap is too big
      if (actualClipDurationMs - overlapMs <= 0) {
        currentStartTimeMs += actualClipDurationMs; 
      }
    }
    
    yield 1.0;
  }
}
