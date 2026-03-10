import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/ui_utils.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/clip.dart';

class ProjectDashboardScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ProjectDashboardScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProjectDashboardScreen> createState() => _ProjectDashboardScreenState();
}

class _ProjectDashboardScreenState extends ConsumerState<ProjectDashboardScreen> {
  String _searchQuery = '';
  String _statusFilter = 'all';
  bool _isMultiSelectMode = false;
  final Set<String> _selectedClipIds = {};

  String _formatDuration(int ms) {
    return '${(ms / 1000).toStringAsFixed(1)}s';
  }

  Future<void> _deleteSelected() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Clips'),
        content: Text('Are you sure you want to delete ${_selectedClipIds.length} clips?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(clipRepositoryProvider);
      for (final id in _selectedClipIds) {
        await repo.deleteClip(id);
      }
      setState(() {
        _selectedClipIds.clear();
        _isMultiSelectMode = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selected clips deleted')),
        );
      }
    }
  }

  Future<void> _markSelectedAsShared() async {
    final repo = ref.read(clipRepositoryProvider);
    int count = 0;
    for (final id in _selectedClipIds) {
      final clip = await repo.getClipById(id);
      if (clip != null) {
        await repo.saveClip(clip.copyWith(status: 'shared'));
        count++;
      }
    }
    setState(() {
      _selectedClipIds.clear();
      _isMultiSelectMode = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Marked $count clips as shared')),
      );
    }
  }

  Future<void> _exportSelected() async {
    // For now, just a placeholder as export logic might be complex
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Exporting ${_selectedClipIds.length} clips...')),
    );
    setState(() {
      _selectedClipIds.clear();
      _isMultiSelectMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Watch the projects Stream to rebuild automatically when DB changes
    final projectsAsync = ref.watch(projectsStreamProvider);

    return projectsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, st) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (projectsList) {
        final project = projectsList.cast<Project>().firstWhere(
            (p) => p.id == widget.projectId,
            orElse: () => Project(name: 'Not found', sourceVideoPath: ''));

        if (project.id != widget.projectId) {
          return const Scaffold(body: Center(child: Text('Project not found')));
        }

        // We also need to fetch the clips for this project
        // Easiest is to use FutureBuilder or Riverpod FutureProvider
        return Scaffold(
          appBar: AppBar(
            leading: _isMultiSelectMode
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        _isMultiSelectMode = false;
                        _selectedClipIds.clear();
                      });
                    },
                  )
                : null,
            title: _isMultiSelectMode ? Text('${_selectedClipIds.length} Selected') : Text(project.name),
            actions: _isMultiSelectMode
                ? [
                    IconButton(
                      icon: const Icon(Icons.share),
                      tooltip: 'Mark Shared',
                      onPressed: _selectedClipIds.isEmpty ? null : _markSelectedAsShared,
                    ),
                    IconButton(
                      icon: const Icon(Icons.file_download),
                      tooltip: 'Export All',
                      onPressed: _selectedClipIds.isEmpty ? null : _exportSelected,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      tooltip: 'Delete Selected',
                      onPressed: _selectedClipIds.isEmpty ? null : _deleteSelected,
                    ),
                  ]
                : [
                    IconButton(onPressed: () {}, icon: const Icon(Icons.settings)),
                  ],
          ),
          body: Column(
            children: [
              // Project Header
              if (!_isMultiSelectMode)
                Container(
                  padding: const EdgeInsets.all(20),
                  color: AppTheme.surfaceHighlight,
                  child: Row(
                    children: [
                      if (project.thumbnailPath.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(project.thumbnailPath),
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => _buildPlaceholder(),
                          ),
                        )
                      else
                        _buildPlaceholder(),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Clips Generated: ${project.clipCount}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text('Total duration: ${_formatDuration(project.totalDurationMs)}',
                                style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              // Filters
              if (!_isMultiSelectMode)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search clips...',
                            prefixIcon: const Icon(Icons.search, color: Colors.white54),
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white.withAlpha(20),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          ),
                          onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: _statusFilter,
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All Status')),
                          DropdownMenuItem(value: 'ready', child: Text('Ready')),
                          DropdownMenuItem(value: 'exported', child: Text('Exported')),
                          DropdownMenuItem(value: 'shared', child: Text('Shared')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _statusFilter = val);
                        },
                      ),
                    ],
                  ),
                ),

              if (!_isMultiSelectMode) const Divider(height: 1),
              // Clips List
              Expanded(
                child: _ClipsListBuilder(
                  projectId: widget.projectId,
                  searchQuery: _searchQuery,
                  statusFilter: _statusFilter,
                  isMultiSelectMode: _isMultiSelectMode,
                  selectedClipIds: _selectedClipIds,
                  onToggleSelection: (id) {
                    setState(() {
                      if (_selectedClipIds.contains(id)) {
                        _selectedClipIds.remove(id);
                        if (_selectedClipIds.isEmpty) {
                          _isMultiSelectMode = false;
                        }
                      } else {
                        _selectedClipIds.add(id);
                      }
                    });
                  },
                  onEnterMultiSelect: (id) {
                    setState(() {
                      _isMultiSelectMode = true;
                      _selectedClipIds.add(id);
                    });
                  },
                  onSelectAll: (ids) {
                    setState(() {
                      _selectedClipIds.addAll(ids);
                    });
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.video_collection, color: Colors.white54),
    );
  }
}

class _ClipsListBuilder extends ConsumerWidget {
  final String projectId;
  final String searchQuery;
  final String statusFilter;
  final bool isMultiSelectMode;
  final Set<String> selectedClipIds;
  final Function(String) onToggleSelection;
  final Function(String) onEnterMultiSelect;
  final Function(List<String>) onSelectAll;

  const _ClipsListBuilder({
    required this.projectId,
    required this.searchQuery,
    required this.statusFilter,
    required this.isMultiSelectMode,
    required this.selectedClipIds,
    required this.onToggleSelection,
    required this.onEnterMultiSelect,
    required this.onSelectAll,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clipRepo = ref.watch(clipRepositoryProvider);

    return StreamBuilder<List<ClipModel>>(
      stream: clipRepo.watchClipsByProjectId(projectId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        var clips = snapshot.data!;
        
        // Apply filters
        if (statusFilter != 'all') {
          clips = clips.where((c) => c.status == statusFilter).toList();
        }
        if (searchQuery.isNotEmpty) {
          clips = clips.where((c) {
            final titleMatch = c.title.toLowerCase().contains(searchQuery);
            final captionMatch = c.caption.toLowerCase().contains(searchQuery);
            final notesMatch = c.notes.toLowerCase().contains(searchQuery);
            final tagMatch = c.hashtags.any((t) => t.toLowerCase().contains(searchQuery));
            return titleMatch || captionMatch || notesMatch || tagMatch;
          }).toList();
        }

        clips.sort((a, b) => a.clipIndex.compareTo(b.clipIndex));

        if (clips.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.movie_creation_outlined, size: 64, color: Colors.white24),
                const SizedBox(height: 16),
                const Text('No clips found', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                if (snapshot.data!.isEmpty) // Only show if genuinely empty
                  ElevatedButton(
                    onPressed: () => context.push('/import'),
                    child: const Text('Add Videos'),
                  )
              ],
            ),
          );
        }

        return Stack(
          children: [
            GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.7,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: clips.length,
              itemBuilder: (context, index) {
                final clip = clips[index];
                return ClipCard(
                  clip: clip,
                  isSelected: selectedClipIds.contains(clip.id),
                  isMultiSelectMode: isMultiSelectMode,
                  onTap: () {
                    if (isMultiSelectMode) {
                      onToggleSelection(clip.id);
                    } else {
                      context.push('/clip-detail/${clip.id}');
                    }
                  },
                  onLongPress: () {
                    if (!isMultiSelectMode) {
                      onEnterMultiSelect(clip.id);
                    }
                  },
                );
              },
            ),
            if (isMultiSelectMode)
              Positioned(
                right: 16,
                bottom: 16,
                child: FloatingActionButton.extended(
                  onPressed: () => onSelectAll(clips.map((c) => c.id).toList()),
                  label: const Text('Select All'),
                  icon: const Icon(Icons.select_all),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ClipCard extends StatelessWidget {
  final ClipModel clip;
  final bool isSelected;
  final bool isMultiSelectMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const ClipCard({
    super.key,
    required this.clip,
    this.isSelected = false,
    this.isMultiSelectMode = false,
    required this.onTap,
    required this.onLongPress,
  });

  Color _getStatusColor() {
    switch (clip.status) {
      case 'ready': return Colors.greenAccent;
      case 'exported': return Colors.blueAccent;
      case 'shared': return Colors.purpleAccent;
      default: return Colors.orangeAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => UiUtils.vibrate(),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Hero(
        tag: 'clip_thumb_${clip.id}',
        child: Card(
          clipBehavior: Clip.antiAlias,
          elevation: isSelected ? 8 : 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isSelected 
              ? BorderSide(color: AppTheme.accent, width: 3)
              : BorderSide.none,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (clip.thumbnailPath.isNotEmpty)
                Image.file(
                  File(clip.thumbnailPath),
                  fit: BoxFit.cover,
                  color: isSelected ? Colors.black.withOpacity(0.5) : null,
                  colorBlendMode: isSelected ? BlendMode.darken : null,
                  errorBuilder: (ctx, err, stack) => const ColoredBox(color: Colors.black26),
                )
              else
                const ColoredBox(color: Colors.black26),
            
            // Overlay gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black87, Colors.transparent],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: [0.0, 0.4],
                ),
              ),
            ),

            // Number badge
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                child: Text('#${clip.clipIndex + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),

            // Selection indicator
            if (isMultiSelectMode)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.accent : Colors.black45,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(
                    isSelected ? Icons.check : null,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              )
            else
              // Status Badge
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: _getStatusColor(), shape: BoxShape.circle),
                ),
              ),
            
            // Bottom Info
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(clip.title.isEmpty ? 'Clip ${clip.clipIndex + 1}' : clip.title, 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), 
                    maxLines: 1, 
                    overflow: TextOverflow.ellipsis),
                  Text('${(clip.durationMs / 1000).toStringAsFixed(1)}s', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}
