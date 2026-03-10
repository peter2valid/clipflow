import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/service_providers.dart';
import '../../../domain/models/clip.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsStreamProvider);
    final clipsAsync = ref.watch(clipRepositoryProvider).watchAllClips();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Analytics & Plan'),
      ),
      body: projectsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (projectsList) {
          return StreamBuilder<List<ClipModel>>(
            stream: clipsAsync,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              final allClips = snapshot.data!;
              
              // Compute Stats
              int totalClips = allClips.length;
              int sharedClips = allClips.where((c) => c.status == 'shared').length;
              int scheduledClips = allClips.where((c) => c.scheduledDate != null && c.status != 'shared').length;
              
              final upcomingClips = allClips.where((c) => c.scheduledDate != null && c.status != 'shared').toList();
              upcomingClips.sort((a, b) => a.scheduledDate!.compareTo(b.scheduledDate!));

              final Map<String, int> platformStats = {};
              for (var clip in allClips) {
                for (var share in clip.shareHistory) {
                  platformStats[share.platform] = (platformStats[share.platform] ?? 0) + 1;
                }
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                   _StatCard(
                    title: 'Overview',
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildCircleStat(context, 'Total', totalClips.toString(), Colors.white24),
                            _buildCircleStat(context, 'Shared', sharedClips.toString(), Theme.of(context).colorScheme.primary),
                            _buildCircleStat(context, 'Scheduled', scheduledClips.toString(), Colors.blueAccent),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (upcomingClips.isNotEmpty) ...[
                    _StatCard(
                      title: 'Content Planner (Upcoming)',
                      child: Column(
                        children: upcomingClips.take(3).map((c) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(c.title.isEmpty ? 'Clip ${c.clipIndex + 1}' : c.title),
                          subtitle: Text('Scheduled for ${c.scheduledDate!.day}/${c.scheduledDate!.month} ${c.scheduledDate!.hour}:${c.scheduledDate!.minute}'),
                          trailing: const Icon(Icons.timer_outlined, size: 16),
                        )).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _StatCard(
                    title: 'Platform Distribution',
                    child: platformStats.isEmpty 
                      ? const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text('No shares yet.', style: TextStyle(color: Colors.white54)),
                        )
                      : Column(
                          children: platformStats.entries.map((e) => ListTile(
                            title: Text(e.key),
                            trailing: Text('${e.value} posts', style: const TextStyle(fontWeight: FontWeight.bold)),
                          )).toList(),
                        ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCircleStat(BuildContext context, String label, String value, Color color) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 4),
          ),
          alignment: Alignment.center,
          child: Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _StatCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
