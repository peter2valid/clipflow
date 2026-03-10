import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/service_providers.dart';
import '../../../domain/models/project.dart';

class ImportVideoScreen extends ConsumerStatefulWidget {
  const ImportVideoScreen({super.key});

  @override
  ConsumerState<ImportVideoScreen> createState() => _ImportVideoScreenState();
}

class _ImportVideoScreenState extends ConsumerState<ImportVideoScreen> {
  String? _selectedVideoPath;
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  int _videoDurationMs = 0;
  Map<String, dynamic> _metadata = {};
  bool _isProcessing = false;

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );

    if (result != null && result.files.single.path != null) {
      final path = result.files.single.path!;
      setState(() {
        _selectedVideoPath = path;
      });
      _initializePlayer(path);
      _extractMetadata(path);
    }
  }

  Future<void> _extractMetadata(String path) async {
    final ffmpegService = ref.read(ffmpegServiceProvider);
    final metadata = await ffmpegService.getVideoMetadata(path);
    setState(() {
      _metadata = metadata;
      _videoDurationMs = metadata['durationMs'] as int? ?? 0;
    });
  }

  void _initializePlayer(String path) {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();

    _videoPlayerController = VideoPlayerController.file(File(path))
      ..initialize().then((_) {
        setState(() {
          _chewieController = ChewieController(
            videoPlayerController: _videoPlayerController!,
            autoPlay: true,
            looping: true,
            aspectRatio: _videoPlayerController!.value.aspectRatio,
            errorBuilder: (context, errorMessage) {
              return Center(child: Text(errorMessage));
            },
          );
        });
      });
  }

  Future<void> _continueToSplitSettings() async {
    if (_selectedVideoPath == null || _videoDurationMs == 0) return;
    
    setState(() { _isProcessing = true; });

    // Create a new Project
    final projectRepo = ref.read(projectRepositoryProvider);
    final fileService = ref.read(fileServiceProvider);
    final ffmpegService = ref.read(ffmpegServiceProvider);

    final newProject = Project(
      name: 'Project ${DateTime.now().toLocal().toString().split('.')[0]}',
      description: 'Resolution: ${_metadata['width']}x${_metadata['height']} • ${_metadata['orientation']}',
      sourceVideoPath: '', // Will be updated after copy
      totalDurationMs: _videoDurationMs,
    );

    // Copy file to local offline storage domain
    final localPath = await fileService.copyVideoToProjectSource(_selectedVideoPath!, newProject.id);
    
    // Generate a thumbnail from the middle of the source video
    final thumbnailPath = await ffmpegService.generateThumbnail(localPath, newProject.id, 'source_cover', _videoDurationMs ~/ 2);

    final finalProject = newProject.copyWith(
      sourceVideoPath: localPath,
      thumbnailPath: thumbnailPath,
    );

    await projectRepo.saveProject(finalProject);

    setState(() { _isProcessing = false; });
    
    if (mounted) {
      // Navigate to split settings. Push replacement so we don't return to import
      context.pushReplacement('/split-settings/${finalProject.id}');
    }
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    final hasVideo = _selectedVideoPath != null && _chewieController != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Video'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: hasVideo
                  ? Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Chewie(controller: _chewieController!),
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.video_call, size: 80, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
                          const SizedBox(height: 16),
                          const Text('Select a video to split', style: TextStyle(fontSize: 18, color: Colors.white70)),
                        ],
                      ),
                    ),
            ),
            if (hasVideo && _metadata.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Duration:', style: TextStyle(color: Colors.white70)),
                        Text('${(_videoDurationMs / 1000).toStringAsFixed(1)} seconds', 
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Resolution:', style: TextStyle(color: Colors.white70)),
                        Text('${_metadata['width']}x${_metadata['height']} (${_metadata['orientation']})', 
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('File Size:', style: TextStyle(color: Colors.white70)),
                        Text(_formatBytes(_metadata['sizeBytes'] as int? ?? 0), 
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!hasVideo)
                    ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _pickVideo,
                      icon: const Icon(Icons.folder),
                      label: const Text('Pick from Gallery'),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _isProcessing ? null : _pickVideo,
                            child: const Text('Change Video'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _continueToSplitSettings,
                            child: _isProcessing 
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text('Next'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
