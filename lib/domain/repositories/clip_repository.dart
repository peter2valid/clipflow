import '../models/clip.dart';

abstract class ClipRepository {
  Future<List<ClipModel>> getClipsByProjectId(String projectId);
  Future<List<ClipModel>> getAllClips();
  Future<ClipModel?> getClipById(String id);
  Future<void> saveClip(ClipModel clip);
  Future<void> deleteClip(String id);
  Future<void> deleteClipsByProjectId(String projectId);
  Stream<List<ClipModel>> watchClipsByProjectId(String projectId);
  Stream<List<ClipModel>> watchAllClips();
}
