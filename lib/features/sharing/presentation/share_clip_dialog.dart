import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/service_providers.dart';
import '../../../domain/models/clip.dart';

class ShareClipDialog extends ConsumerStatefulWidget {
  final ClipModel clip;

  const ShareClipDialog({super.key, required this.clip});

  static Future<void> show(BuildContext context, ClipModel clip) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShareClipDialog(clip: clip),
    );
  }

  @override
  ConsumerState<ShareClipDialog> createState() => _ShareClipDialogState();
}

class _ShareClipDialogState extends ConsumerState<ShareClipDialog> {
  final List<String> _platforms = ['TikTok', 'Instagram', 'YouTube Shorts', 'X (Twitter)', 'Other'];
  String? _selectedPlatform;
  bool _isSharing = false;

  void _handleShare() async {
    if (_selectedPlatform == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a platform to track')),
      );
      return;
    }

    setState(() => _isSharing = true);
    final shareService = ref.read(shareServiceProvider);
    final clipRepo = ref.read(clipRepositoryProvider);

    final success = await shareService.shareClip(widget.clip);

    if (success && mounted) {
      // Create new share entry
      final newEntry = ShareEntry(
        platform: _selectedPlatform!,
        sharedAt: DateTime.now(),
      );

      // Update clip status
      final updatedClip = widget.clip.copyWith(
        status: 'shared',
        shareHistory: [...widget.clip.shareHistory, newEntry],
      );

      await clipRepo.saveClip(updatedClip);

      if (mounted) {
        context.pop(); // dismiss dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Marked as shared to $_selectedPlatform!')),
        );
      }
    } else {
      setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Share Clip', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Where are you sharing this clip? This helps track your progress.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 24),
            
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _platforms.map((platform) {
                final isSelected = _selectedPlatform == platform;
                return ChoiceChip(
                  label: Text(platform),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => _selectedPlatform = selected ? platform : null);
                  },
                  selectedColor: Theme.of(context).colorScheme.primary.withAlpha(50),
                  checkmarkColor: Theme.of(context).colorScheme.primary,
                  side: isSelected ? BorderSide(color: Theme.of(context).colorScheme.primary) : BorderSide.none,
                );
              }).toList(),
            ),
            
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isSharing ? null : _handleShare,
              child: _isSharing 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Share Video Now'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            )
          ],
        ),
      ),
    );
  }
}
