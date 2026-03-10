import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/models/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../local/hive_setup.dart';

class LocalProjectRepository implements ProjectRepository {
  final Box<Project> _box = HiveSetup.projectsBox;

  @override
  Future<List<Project>> getAllProjects() async {
    return _box.values.toList();
  }

  @override
  Future<Project?> getProjectById(String id) async {
    try {
      return _box.values.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveProject(Project project) async {
    // Determine the key for hive mapping
    final matchKeys = _box.keys.where((k) {
      final p = _box.get(k);
      return p != null && p.id == project.id;
    }).toList();

    if (matchKeys.isNotEmpty) {
      await _box.put(matchKeys.first, project);
    } else {
      await _box.add(project);
    }
  }

  @override
  Future<void> deleteProject(String id) async {
    final matchKeys = _box.keys.where((k) {
      final p = _box.get(k);
      return p != null && p.id == id;
    }).toList();

    if (matchKeys.isNotEmpty) {
      await _box.delete(matchKeys.first);
    }
  }

  @override
  Stream<List<Project>> watchProjects() async* {
    yield _box.values.toList();
    await for (final _ in _box.watch()) {
      yield _box.values.toList();
    }
  }
}
