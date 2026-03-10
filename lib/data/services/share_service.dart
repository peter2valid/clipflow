import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/models/clip.dart';
import '../../domain/repositories/clip_repository.dart';

class ShareService {
  final ClipRepository clipRepository;

  ShareService(this.clipRepository);

  /// Opens the native share sheet to share the video clip file.
  Future<bool> shareClip(ClipModel clip) async {
    try {
      final file = File(clip.localVideoPath);
      if (!await file.exists()) {
        debugPrint('File does not exist: ${clip.localVideoPath}');
        return false;
      }

      // We share the physical file using XFile from share_plus
      final xFile = XFile(file.path);
      
      final shareText = _buildShareText(clip);

      // ignore: deprecated_member_use
      final result = await Share.shareXFiles(
        [xFile],
        text: shareText.isNotEmpty ? shareText : null,
      );

      // share_plus 7.0+ returns a ShareResult
      if (result.status == ShareResultStatus.success) {
        // Here we could automatically assume it was shared.
        // But some platforms might not return success accurately depending on user cancellation.
        // We will mark it as shared regardless for the MVP.
        return true;
      }

      // If user dismisses the dialog
      return false;
    } catch (e) {
      debugPrint('Error sharing clip: $e');
      return false;
    }
  }

  String _buildShareText(ClipModel clip) {
    final buffer = StringBuffer();
    if (clip.caption.isNotEmpty) {
      buffer.writeln(clip.caption);
      buffer.writeln();
    }
    if (clip.hashtags.isNotEmpty) {
      buffer.writeln(clip.hashtags.join(' '));
    }
    return buffer.toString().trim();
  }
}
