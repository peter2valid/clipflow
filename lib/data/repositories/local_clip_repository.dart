import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/models/clip.dart';
import '../../domain/repositories/clip_repository.dart';
import '../local/hive_setup.dart';

class LocalClipRepository implements ClipRepository {
  final Box<ClipModel> _box = HiveSetup.clipsBox;

  @override
  Future<List<ClipModel>> getClipsByProjectId(String projectId) async {
    return _box.values.where((c) => c.projectId == projectId).toList();
  }

  @override
  Future<List<ClipModel>> getAllClips() async {
    return _box.values.toList();
  }

  @override
  Future<ClipModel?> getClipById(String id) async {
    try {
      return _box.values.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveClip(ClipModel clip) async {
    final matchKeys = _box.keys.where((k) {
      final c = _box.get(k);
      return c != null && c.id == clip.id;
    }).toList();

    if (matchKeys.isNotEmpty) {
      await _box.put(matchKeys.first, clip);
    } else {
      await _box.add(clip);
    }
  }

  @override
  Future<void> deleteClip(String id) async {
    final matchKeys = _box.keys.where((k) {
      final c = _box.get(k);
      return c != null && c.id == id;
    }).toList();

    if (matchKeys.isNotEmpty) {
      await _box.delete(matchKeys.first);
    }
  }

  @override
  Future<void> deleteClipsByProjectId(String projectId) async {
    final matchKeys = _box.keys.where((k) {
      final c = _box.get(k);
      return c != null && c.projectId == projectId;
    }).toList();

    await _box.deleteAll(matchKeys);
  }

  @override
  Stream<List<ClipModel>> watchClipsByProjectId(String projectId) async* {
    yield _box.values.where((c) => c.projectId == projectId).toList();
    await for (final _ in _box.watch()) {
      yield _box.values.where((c) => c.projectId == projectId).toList();
    }
  }

  @override
  Stream<List<ClipModel>> watchAllClips() async* {
    yield _box.values.toList();
    await for (final _ in _box.watch()) {
      yield _box.values.toList();
    }
  }
}
