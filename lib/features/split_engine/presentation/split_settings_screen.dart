import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/utils/ui_utils.dart';
import '../../../domain/models/project.dart';

class SplitSettingsScreen extends ConsumerStatefulWidget {
  final String projectId;
  const SplitSettingsScreen({super.key, required this.projectId});

  @override
  ConsumerState<SplitSettingsScreen> createState() => _SplitSettingsScreenState();
}

enum SplitMode { byCount, byDuration, byPreset }

class _SplitSettingsScreenState extends ConsumerState<SplitSettingsScreen> {
  SplitMode _splitMode = SplitMode.byDuration;
  int _numberOfClips = 5;
  int _clipDurationSeconds = 30;
  String _selectedPreset = 'TikTok (60s)';
  bool _skipSmallLastSegment = true;
  int _overlapSeconds = 0;
  Project? _project;

  final List<int> _presetDurations = [10, 20, 30, 50, 60, 90];
  final Map<String, int> _platformPresets = {
    'TikTok (15s)': 15,
    'TikTok (60s)': 60,
    'IG Reels (90s)': 90,
    'YT Shorts (60s)': 60,
    'FB Reels (90s)': 90,
    'WA Status (30s)': 30,
  };

  @override
  void initState() {
    super.initState();
    _loadProject();
  }

  Future<void> _loadProject() async {
    final repo = ref.read(projectRepositoryProvider);
    final p = await repo.getProjectById(widget.projectId);
    if (mounted) {
      setState(() {
        _project = p;
      });
    }
  }

  String _formatDuration(int ms) {
    final totalSeconds = ms ~/ 1000;
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    if (m > 0) {
      return '${m}m ${s}s';
    }
    return '${s}s';
  }

  void _startProcessing() {
    if (_project == null) return;
    UiUtils.vibrate();
    
    int value;
    if (_splitMode == SplitMode.byCount) {
      value = _numberOfClips;
    } else if (_splitMode == SplitMode.byPreset) {
      value = _platformPresets[_selectedPreset]! * 1000;
    } else {
      value = _clipDurationSeconds * 1000;
    }

    final Map<String, dynamic> extra = {
      'mode': _splitMode == SplitMode.byCount ? 'count' : 'duration', // Presets are just duration under the hood
      'value': value,
      'skipSmallLastSegment': _skipSmallLastSegment,
      'overlapSeconds': _overlapSeconds,
      'presetName': _splitMode == SplitMode.byPreset ? _selectedPreset : null,
    };

    // Save settings to project
    final updatedProject = _project!.copyWith(splitSettings: extra);
    ref.read(projectRepositoryProvider).saveProject(updatedProject);

    context.pushReplacement('/processing/${widget.projectId}', extra: extra);
  }

  @override
  Widget build(BuildContext context) {
    if (_project == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final int totalDurationMs = _project!.totalDurationMs;
    int estimatedClips;
    int estimatedClipDuration;

    if (_splitMode == SplitMode.byCount) {
      estimatedClips = _numberOfClips;
      estimatedClipDuration = totalDurationMs ~/ _numberOfClips;
    } else if (_splitMode == SplitMode.byPreset) {
      estimatedClipDuration = _platformPresets[_selectedPreset]! * 1000;
      estimatedClips = (totalDurationMs / estimatedClipDuration).ceil();
    } else {
      estimatedClipDuration = _clipDurationSeconds * 1000;
      estimatedClips = (totalDurationMs / estimatedClipDuration).ceil();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Split Settings'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Project Info Header
              Row(
                children: [
                  if (_project!.thumbnailPath.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_project!.thumbnailPath),
                        height: 80,
                        width: 80,
                        fit: BoxFit.cover,
                      ),
                    ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_project!.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Text('Total Duration: ${_formatDuration(totalDurationMs)}', style: const TextStyle(color: Colors.white54)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              
              // Mode Selection
              SegmentedButton<SplitMode>(
                segments: const [
                  ButtonSegment(value: SplitMode.byDuration, label: Text('Duration')),
                  ButtonSegment(value: SplitMode.byCount, label: Text('Count')),
                  ButtonSegment(value: SplitMode.byPreset, label: Text('Preset')),
                ],
                selected: {_splitMode},
                onSelectionChanged: (newSelection) {
                  UiUtils.vibrate();
                  setState(() {
                    _splitMode = newSelection.first;
                  });
                },
              ),
              const SizedBox(height: 32),

              if (_splitMode == SplitMode.byDuration) ...[
                const Text('Clip Duration', style: TextStyle(fontSize: 16, color: Colors.white70)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ..._presetDurations.map((d) => ChoiceChip(
                      label: Text('${d}s'),
                      selected: _clipDurationSeconds == d,
                      onSelected: (selected) {
                        if (selected) {
                          UiUtils.vibrate();
                          setState(() => _clipDurationSeconds = d);
                        }
                      },
                    )),
                    ChoiceChip(
                      label: const Text('Custom'),
                      selected: !_presetDurations.contains(_clipDurationSeconds),
                      onSelected: (selected) async {
                        if (selected) {
                          UiUtils.vibrate();
                          final result = await _showCustomDurationDialog();
                          if (result != null) {
                            setState(() => _clipDurationSeconds = result);
                          }
                        }
                      },
                    ),
                  ],
                ),
              ] else if (_splitMode == SplitMode.byPreset) ...[
                const Text('Platform Preset', style: TextStyle(fontSize: 16, color: Colors.white70)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _platformPresets.keys.map((p) => ChoiceChip(
                    label: Text(p),
                    selected: _selectedPreset == p,
                    onSelected: (selected) {
                      if (selected) {
                        UiUtils.vibrate();
                        setState(() => _selectedPreset = p);
                      }
                    },
                  )).toList(),
                ),
              ] else ...[
                const Text('Number of Clips', style: TextStyle(fontSize: 16, color: Colors.white70)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(10),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$_numberOfClips Clips',
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 24),
                      Slider(
                        value: _numberOfClips.toDouble(),
                        min: 2,
                        max: 50,
                        divisions: 48,
                        activeColor: Theme.of(context).colorScheme.primary,
                        onChanged: (val) {
                          if (val.toInt() != _numberOfClips) {
                            UiUtils.vibrate();
                          }
                          setState(() {
                            _numberOfClips = val.toInt();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 32),
              
              // Advanced Settings
              ExpansionTile(
                title: const Text('Advanced Settings'),
                initiallyExpanded: false,
                children: [
                  SwitchListTile(
                    title: const Text('Skip small last segment'),
                    subtitle: const Text('Ignore the last clip if it\'s less than 3 seconds'),
                    value: _skipSmallLastSegment,
                    onChanged: (val) => setState(() => _skipSmallLastSegment = val),
                  ),
                  ListTile(
                    title: const Text('Overlap Seconds'),
                    subtitle: Text('Clips will overlap by $_overlapSeconds seconds'),
                    trailing: DropdownButton<int>(
                      value: _overlapSeconds,
                      items: [0, 1, 2, 3, 5].map((e) => DropdownMenuItem(value: e, child: Text('${e}s'))).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _overlapSeconds = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Summary Info
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withAlpha(10)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Estimated clips to create:', style: TextStyle(color: Colors.white54)),
                        Text('$estimatedClips', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Average clip length:', style: TextStyle(color: Colors.white54)),
                        Text(_formatDuration(estimatedClipDuration), 
                          style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 18)),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 48),
              ElevatedButton.icon(
                onPressed: _startProcessing,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Start Splitting', style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Future<int?> _showCustomDurationDialog() async {
    int minutes = _clipDurationSeconds ~/ 60;
    int seconds = _clipDurationSeconds % 60;
    
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Custom Duration'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter duration in minutes and seconds'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: minutes.toString(),
                    decoration: const InputDecoration(labelText: 'Minutes', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    onChanged: (val) => minutes = int.tryParse(val) ?? 0,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: seconds.toString(),
                    decoration: const InputDecoration(labelText: 'Seconds', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    onChanged: (val) => seconds = int.tryParse(val) ?? 0,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, (minutes * 60) + seconds),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }
}
