import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

import 'package:intl/intl.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/utils/ui_utils.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/models/clip.dart';
import '../../sharing/presentation/share_clip_dialog.dart';

class ClipDetailScreen extends ConsumerStatefulWidget {
  final String clipId;
  const ClipDetailScreen({super.key, required this.clipId});

  @override
  ConsumerState<ClipDetailScreen> createState() => _ClipDetailScreenState();
}

class _ClipDetailScreenState extends ConsumerState<ClipDetailScreen> {
  ClipModel? _clip;
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;

  // Editing Controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _captionController = TextEditingController();
  final TextEditingController _hashtagsController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _viewsController = TextEditingController();
  final TextEditingController _likesController = TextEditingController();
  final TextEditingController _commentsController = TextEditingController();
  final TextEditingController _sharesController = TextEditingController();
  final TextEditingController _savesController = TextEditingController();

  bool _isEditing = false;
  bool _isLoading = true;
  String _selectedSafeZone = 'None';

  final List<String> _safeZones = ['None', 'TikTok', 'IG Reels', 'YT Shorts'];

  @override
  void initState() {
    super.initState();
    _loadClip();
  }

  Future<void> _loadClip() async {
    final repo = ref.read(clipRepositoryProvider);
    final clip = await repo.getClipById(widget.clipId);
    
    if (clip != null && mounted) {
      setState(() {
        _clip = clip;
        _titleController.text = clip.title.isEmpty ? 'Clip ${clip.clipIndex + 1}' : clip.title;
        _captionController.text = clip.caption;
        _hashtagsController.text = clip.hashtags.join(' ');
        _notesController.text = clip.notes;
        _viewsController.text = clip.views.toString();
        _likesController.text = clip.likes.toString();
        _commentsController.text = clip.comments.toString();
        _sharesController.text = clip.shares.toString();
        _savesController.text = clip.saves.toString();
        _isLoading = false;
      });
      _initializePlayer(clip.localVideoPath);
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _initializePlayer(String path) {
    if (path.isEmpty) return;
    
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

  Future<void> _saveMetadata() async {
    if (_clip == null) return;
    final repo = ref.read(clipRepositoryProvider);
    
    final tags = _hashtagsController.text.split(' ').where((e) => e.trim().isNotEmpty).toList();
    
    final updatedClip = _clip!.copyWith(
      title: _titleController.text,
      caption: _captionController.text,
      hashtags: tags,
      notes: _notesController.text,
      views: int.tryParse(_viewsController.text) ?? 0,
      likes: int.tryParse(_likesController.text) ?? 0,
      comments: int.tryParse(_commentsController.text) ?? 0,
      shares: int.tryParse(_sharesController.text) ?? 0,
      saves: int.tryParse(_savesController.text) ?? 0,
    );
    
    await repo.saveClip(updatedClip);
    
    setState(() {
      _clip = updatedClip;
      _isEditing = false;
    });
    
    if (mounted) {
      UiUtils.vibrateSuccess();
      UiUtils.showSnackBar(context, 'Clip details updated');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _captionController.dispose();
    _hashtagsController.dispose();
    _notesController.dispose();
    _viewsController.dispose();
    _likesController.dispose();
    _commentsController.dispose();
    _sharesController.dispose();
    _savesController.dispose();
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  Widget _buildSafeZoneOverlay() {
    if (_selectedSafeZone == 'None') return const SizedBox.shrink();

    // These are approximations of safe zones for a 9:16 video
    double bottomMargin = 0;
    double rightMargin = 0;
    double topMargin = 0;

    if (_selectedSafeZone == 'TikTok') {
      bottomMargin = 0.25; // bottom 25% is unsafe (caption/music)
      rightMargin = 0.15; // right 15% is unsafe (icons)
      topMargin = 0.1; // top 10% unsafe
    } else if (_selectedSafeZone == 'IG Reels') {
      bottomMargin = 0.2; 
      rightMargin = 0.12; 
      topMargin = 0.1;
    } else if (_selectedSafeZone == 'YT Shorts') {
      bottomMargin = 0.2; 
      rightMargin = 0.15; 
      topMargin = 0.05;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        return Stack(
          children: [
            // Top unsafe area
            Positioned(
              top: 0, left: 0, right: 0, height: h * topMargin,
              child: Container(color: Colors.red.withValues(alpha: 0.3)),
            ),
            // Bottom unsafe area
            Positioned(
              bottom: 0, left: 0, right: 0, height: h * bottomMargin,
              child: Container(color: Colors.red.withValues(alpha: 0.3)),
            ),
            // Right unsafe area
            Positioned(
              top: h * topMargin, bottom: h * bottomMargin, right: 0, width: w * rightMargin,
              child: Container(color: Colors.red.withValues(alpha: 0.3)),
            ),
            // Safe Zone outline
            Positioned(
              top: h * topMargin, bottom: h * bottomMargin, left: 0, right: w * rightMargin,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.greenAccent, width: 2),
                ),
                alignment: Alignment.center,
                child: const Text('SAFE ZONE', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_clip == null) return const Scaffold(body: Center(child: Text('Clip not found')));

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Clip' : _clip!.title.isEmpty ? 'Clip ${_clip!.clipIndex + 1}' : _clip!.title),
        actions: [
          IconButton(
            icon: Icon(_clip!.isFavorite ? Icons.star : Icons.star_border),
            color: _clip!.isFavorite ? Colors.amber : Colors.white,
            onPressed: () async {
              UiUtils.vibrate();
              final newClip = _clip!.copyWith(isFavorite: !_clip!.isFavorite);
              await ref.read(clipRepositoryProvider).saveClip(newClip);
              if (!context.mounted) return;
              UiUtils.showSnackBar(context, newClip.isFavorite ? 'Added to favorites' : 'Removed from favorites');
              setState(() => _clip = newClip);
            },
          ),
          if (!_isEditing)
            IconButton(icon: const Icon(Icons.edit_note), onPressed: () {
              UiUtils.vibrate();
              setState(() => _isEditing = true);
            })
          else ...[
            IconButton(
              icon: const Icon(Icons.close), 
              onPressed: () {
                UiUtils.vibrate();
                setState(() {
                  _isEditing = false;
                  // Reset fields
                  _titleController.text = _clip!.title.isEmpty ? 'Clip ${_clip!.clipIndex + 1}' : _clip!.title;
                  _captionController.text = _clip!.caption;
                  _hashtagsController.text = _clip!.hashtags.join(' ');
                  _notesController.text = _clip!.notes;
                  _viewsController.text = _clip!.views.toString();
                  _likesController.text = _clip!.likes.toString();
                  _commentsController.text = _clip!.comments.toString();
                  _sharesController.text = _clip!.shares.toString();
                  _savesController.text = _clip!.saves.toString();
                });
              }
            ),
            IconButton(
              icon: const Icon(Icons.check, color: AppTheme.accent), 
              onPressed: () {
                _saveMetadata();
              }
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Video Preview Area
            Hero(
              tag: 'clip_thumb_${_clip!.id}',
              child: AspectRatio(
                aspectRatio: 9 / 16, // Assuming mostly vertical video
                child: Container(
                  color: Colors.black,
                  child: _chewieController != null
                      ? Stack(
                          children: [
                            Chewie(controller: _chewieController!),
                            _buildSafeZoneOverlay(),
                          ],
                        )
                      : const Center(child: CircularProgressIndicator()),
                ),
              ),
            ),
            
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: _isEditing ? _buildEditForm() : _buildViewMode(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Status', style: TextStyle(color: Colors.white54, fontSize: 12)),
                Text(_clip!.status.toUpperCase(), 
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
              ],
            ),
            // Safe zone selector
            Row(
              children: [
                const Text('Safe Zone: ', style: TextStyle(color: Colors.white54, fontSize: 12)),
                DropdownButton<String>(
                  value: _selectedSafeZone,
                  underline: const SizedBox(),
                  style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.bold),
                  items: _safeZones.map((z) => DropdownMenuItem(value: z, child: Text(z))).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _selectedSafeZone = v);
                    }
                  }
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        _buildDetailItem('Title', _clip!.title.isEmpty ? 'Clip ${_clip!.clipIndex + 1}' : _clip!.title),
        _buildDetailItem('Caption', _clip!.caption.isEmpty ? 'None' : _clip!.caption),
        _buildDetailItem('Hashtags', _clip!.hashtags.isEmpty ? 'None' : _clip!.hashtags.map((e) => '#$e').join(' ')),
        _buildDetailItem('Notes', _clip!.notes.isEmpty ? 'None' : _clip!.notes),
        const SizedBox(height: 8),
        const Text('Manual Analytics', style: TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStat('Views', _clip!.views.toString()),
            _buildStat('Likes', _clip!.likes.toString()),
            _buildStat('Comments', _clip!.comments.toString()),
            _buildStat('Shares', _clip!.shares.toString()),
            _buildStat('Saves', _clip!.saves.toString()),
          ],
        ),
        const Divider(color: Colors.white12, height: 32),
        _buildDetailItem(
          'Schedule',
          _clip!.scheduledDate == null 
              ? 'Not scheduled' 
              : DateFormat('MMM dd, yyyy HH:mm').format(_clip!.scheduledDate!)
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              UiUtils.vibrate();
              ShareClipDialog.show(context, _clip!);
            },
            icon: const Icon(Icons.share),
            label: const Text('Share Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.accent)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white54)),
      ],
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 16)),
        const Divider(color: Colors.white12, height: 24),
      ],
    );
  }

  Widget _buildEditForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _titleController,
          decoration: const InputDecoration(
            labelText: 'Title', 
            hintText: 'Video title',
            prefixIcon: Icon(Icons.title),
          ),
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _captionController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Caption', 
            hintText: 'Social media post caption',
            prefixIcon: Icon(Icons.description),
          ),
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _hashtagsController,
          decoration: const InputDecoration(
            labelText: 'Hashtags', 
            hintText: 'fyp trending viral',
            prefixIcon: Icon(Icons.tag),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _notesController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Internal Notes', 
            hintText: 'Notes for yourself',
            prefixIcon: Icon(Icons.notes),
          ),
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 24),

        const Text('Manual Analytics', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _viewsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Views', prefixIcon: Icon(Icons.remove_red_eye, size: 16)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _likesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Likes', prefixIcon: Icon(Icons.thumb_up, size: 16)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _commentsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Comments', prefixIcon: Icon(Icons.comment, size: 16)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _sharesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Shares', prefixIcon: Icon(Icons.share, size: 16)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _savesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Saves', prefixIcon: Icon(Icons.bookmark, size: 16)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        
        // Scheduling
        InkWell(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _clip!.scheduledDate ?? DateTime.now(),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (date != null && mounted) {
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(_clip!.scheduledDate ?? DateTime.now()),
              );
              if (time != null && mounted) {
                setState(() {
                  _clip = _clip!.copyWith(
                    scheduledDate: DateTime(date.year, date.month, date.day, time.hour, time.minute),
                  );
                });
              }
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(10)),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month, color: Colors.white70),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Content Planner (Scheduling)', style: TextStyle(fontSize: 12, color: Colors.white54)),
                      Text(
                        _clip!.scheduledDate == null 
                            ? 'Set a reminder to share this' 
                            : DateFormat('MMM dd, yyyy HH:mm').format(_clip!.scheduledDate!),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Text(_clip!.scheduledDate == null ? 'ADD' : 'EDIT', 
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: _saveMetadata, 
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          child: const Text('Save Details'),
        ),
      ],
    );
  }
}
