import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/ui_utils.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/clip.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ClipFlow Projects'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Analytics',
            onPressed: () => context.push('/analytics'),
          ),
        ],
      ),
      body: projectsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (projectsList) {
          final projects = projectsList.cast<Project>();
          
          if (projects.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.video_library_outlined, size: 80, color: Colors.white24),
                    ),
                    const SizedBox(height: 24),
                    const Text('Start your first project', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    const Text(
                      'Import a video and we\'ll help you split it into perfect clips for social media.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 16),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                      onPressed: () {
                        UiUtils.vibrate();
                        context.push('/import');
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('New Project', style: TextStyle(fontSize: 16)),
                    )
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final p = projects[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: InkWell(
                  onTap: () {
                    UiUtils.vibrate();
                    context.push('/dashboard/${p.id}');
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceHighlight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withAlpha(10)),
                    ),
                    child: Row(
                      children: [
                        // Project Thumbnail
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: p.thumbnailPath.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(
                                    File(p.thumbnailPath),
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder: (ctx, err, stack) => _buildPlaceholder(),
                                  ),
                                )
                              : _buildPlaceholder(),
                        ),
                        // Project Info
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${p.clipCount} clips • ${(p.totalDurationMs / 1000).toStringAsFixed(1)}s total',
                                  style: const TextStyle(color: Colors.white54, fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, color: Colors.white54),
                          onSelected: (value) {
                            if (value == 'rename') {
                              _showRenameDialog(context, ref, p);
                            } else if (value == 'duplicate') {
                              _duplicateProject(context, ref, p);
                            } else if (value == 'delete') {
                              _confirmDelete(context, ref, p);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'rename',
                              child: ListTile(
                                leading: Icon(Icons.edit, size: 20),
                                title: Text('Rename'),
                                contentPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'duplicate',
                              child: ListTile(
                                leading: Icon(Icons.copy, size: 20),
                                title: Text('Duplicate'),
                                contentPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                leading: Icon(Icons.delete, size: 20, color: Colors.redAccent),
                                title: Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                contentPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: projectsAsync.maybeWhen(
        data: (list) => list.isEmpty
            ? null
            : FloatingActionButton.extended(
                onPressed: () {
                  UiUtils.vibrate();
                  context.push('/import');
                },
                backgroundColor: Theme.of(context).colorScheme.primary,
                icon: const Icon(Icons.add),
                label: const Text('New Project'),
              ),
        orElse: () => null,
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.movie_outlined, color: Colors.white24, size: 30),
    );
  }

  Future<void> _showRenameDialog(BuildContext context, WidgetRef ref, Project project) async {
    final controller = TextEditingController(text: project.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Project'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Project Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName != project.name) {
      final repo = ref.read(projectRepositoryProvider);
      final updatedProject = project.copyWith(name: newName);
      await repo.saveProject(updatedProject);
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Project project) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Project'),
        content: Text('Are you sure you want to delete "${project.name}"? This cannot be undone and will delete all clips and exports.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // 1. Delete project from DB
      final projectRepo = ref.read(projectRepositoryProvider);
      await projectRepo.deleteProject(project.id);
      
      // 2. Delete all associated clips from DB
      final clipRepo = ref.read(clipRepositoryProvider);
      await clipRepo.deleteClipsByProjectId(project.id);
      
      // 3. Delete from filesystem
      final fileService = ref.read(fileServiceProvider);
      await fileService.deleteProjectDirectory(project.id);
    }
  }

  Future<void> _duplicateProject(BuildContext context, WidgetRef ref, Project project) async {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final fileService = ref.read(fileServiceProvider);
      final projectRepo = ref.read(projectRepositoryProvider);
      final clipRepo = ref.read(clipRepositoryProvider);

      final newProjectId = const Uuid().v4();
      
      // 1. Duplicate filesystem
      await fileService.duplicateProjectDirectory(project.id, newProjectId);

      // We need to fix paths for the new project in DB objects
      String fixPath(String original) {
        if (original.isEmpty) return original;
        return original.replaceAll(project.id, newProjectId);
      }

      // 2. Duplicate Project Model
      final newProject = project.copyWith(
        name: '${project.name} (Copy)',
        sourceVideoPath: fixPath(project.sourceVideoPath),
        thumbnailPath: fixPath(project.thumbnailPath),
        updatedAt: DateTime.now(),
      );
      newProject.id = newProjectId; // ID cannot be copied directly via copyWith without modifying copyWith, so we overwrite if it's not final or we update copyWith.
      // Wait, let's just create a new project and copy properties.
      final safeNewProject = Project(
        id: newProjectId,
        name: '${project.name} (Copy)',
        description: project.description,
        sourceVideoPath: fixPath(project.sourceVideoPath),
        totalDurationMs: project.totalDurationMs,
        thumbnailPath: fixPath(project.thumbnailPath),
        clipCount: project.clipCount,
        splitSettings: Map.from(project.splitSettings),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await projectRepo.saveProject(safeNewProject);

      // 3. Duplicate Clips
      final clips = await clipRepo.getClipsByProjectId(project.id);
      for (final clip in clips) {
        final newClipId = const Uuid().v4();
        final newClip = clip.copyWith(
          projectId: newProjectId,
          localVideoPath: fixPath(clip.localVideoPath),
          thumbnailPath: fixPath(clip.thumbnailPath),
          updatedAt: DateTime.now(),
        );
        newClip.id = newClipId; // Assuming id isn't final. If it is final, we'll need a better copyWith. 
        // We'll create it via constructor to be safe
        final safeNewClip = ClipModel(
          id: newClipId,
          projectId: newProjectId,
          clipIndex: clip.clipIndex,
          localVideoPath: fixPath(clip.localVideoPath),
          thumbnailPath: fixPath(clip.thumbnailPath),
          durationMs: clip.durationMs,
          startTimeMs: clip.startTimeMs,
          endTimeMs: clip.endTimeMs,
          title: clip.title,
          caption: clip.caption,
          hashtags: List.from(clip.hashtags),
          notes: clip.notes,
          status: clip.status,
          shareStatus: clip.shareStatus,
          sharedPlatforms: List.from(clip.sharedPlatforms),
          shareCount: clip.shareCount,
          isFavorite: clip.isFavorite,
          scheduledDate: clip.scheduledDate,
          postedDate: clip.postedDate,
          views: clip.views,
          likes: clip.likes,
          comments: clip.comments,
          shares: clip.shares,
          saves: clip.saves,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await clipRepo.saveClip(safeNewClip);
      }

    } finally {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
      }
    }
  }
}
