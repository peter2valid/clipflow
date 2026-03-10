import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/theme/app_theme.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  final String projectId;
  final Map<String, dynamic> splitSettings;

  const ProcessingScreen({
    super.key,
    required this.projectId,
    required this.splitSettings,
  });

  @override
  ConsumerState<ProcessingScreen> createState() => _SplitProcessingScreenState();
}

class _SplitProcessingScreenState extends ConsumerState<ProcessingScreen> {
  double _progress = 0.0;
  bool _hasError = false;
  int _actualClipCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startProcessing();
    });
  }

  Future<void> _startProcessing() async {
    final projectRepo = ref.read(projectRepositoryProvider);
    final clipRepo = ref.read(clipRepositoryProvider);
    final ffmpegService = ref.read(ffmpegServiceProvider);
    final notificationService = ref.read(notificationServiceProvider);

    final project = await projectRepo.getProjectById(widget.projectId);
    
    if (project == null || project.sourceVideoPath.isEmpty) {
      setState(() => _hasError = true);
      return;
    }

    final mode = widget.splitSettings['mode'] as String;
    final value = widget.splitSettings['value'] as int;
    final overlapSeconds = widget.splitSettings['overlapSeconds'] as int? ?? 0;
    final skipSmallLastSegment = widget.splitSettings['skipSmallLastSegment'] as bool? ?? false;

    int? numberOfClips;
    int? clipDurationMs;

    if (mode == 'count') {
      numberOfClips = value;
      _actualClipCount = numberOfClips;
    } else {
      clipDurationMs = value;
      _actualClipCount = (project.totalDurationMs / clipDurationMs).ceil();
    }

    final stream = ffmpegService.processSplitIntoClips(
      sourceVideoPath: project.sourceVideoPath,
      projectId: project.id,
      totalDurationMs: project.totalDurationMs,
      numberOfClips: numberOfClips,
      clipDurationMs: clipDurationMs,
      overlapSeconds: overlapSeconds,
      skipSmallLastSegment: skipSmallLastSegment,
      onClipGenerated: (newClip) async {
        await clipRepo.saveClip(newClip);
      },
    );

    await for (final progressValue in stream) {
      if (mounted) {
        setState(() {
          _progress = progressValue;
        });
      }
    }

    // Update project stats when done
    if (mounted && !_hasError) {
      final finalProject = project.copyWith(
        clipCount: _actualClipCount,
      );
      await projectRepo.saveProject(finalProject);
      
      await notificationService.showNotification(
        id: widget.projectId.hashCode,
        title: 'ClipFlow Processing Complete',
        body: 'Your $_actualClipCount clips are ready to share!',
      );

      if (!mounted) return;
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDone = _progress >= 1.0;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_hasError) ...[
                const Icon(Icons.error_outline, color: Colors.red, size: 80),
                const SizedBox(height: 24),
                const Text('An error occurred while creating clips.', style: TextStyle(fontSize: 18), textAlign: TextAlign.center),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Return Home'),
                ),
              ] else ...[
                if (!isDone)
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: _progress),
                    duration: const Duration(milliseconds: 500),
                    builder: (context, value, _) {
                      return SizedBox(
                        height: 120,
                        width: 120,
                        child: CircularProgressIndicator(
                          value: value,
                          strokeWidth: 10,
                          backgroundColor: AppTheme.surfaceHighlight,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      );
                    },
                  )
                else
                  const Icon(Icons.check_circle, color: Colors.green, size: 120),
                
                const SizedBox(height: 40),
                Text(
                  isDone 
                      ? 'All $_actualClipCount clips generated!' 
                      : 'Cutting original video...\n${(_progress * 100).toInt()}%',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                if (!isDone) ...[
                  const SizedBox(height: 16),
                  const Text('Please don\'t close the app.', style: TextStyle(color: Colors.white54)),
                ]
              ]
            ],
          ),
        ),
      ),
    );
  }
}
