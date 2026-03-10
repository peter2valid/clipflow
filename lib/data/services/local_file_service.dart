import 'dart:io';
import 'package:path_provider/path_provider.dart';

class LocalFileService {
  /// Ensures the existence of the base app directory.
  Future<String> getAppStorageBasePath() async {
    final rootDir = await getApplicationDocumentsDirectory();
    final appDir = Directory('${rootDir.path}/clipflow');
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }
    return appDir.path;
  }

  /// Creates a specific directory for a Project under the app data.
  Future<String> createProjectDirectory(String projectId) async {
    final basePath = await getAppStorageBasePath();
    final projectDir = Directory('$basePath/projects/$projectId');
    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }
    // Also create subfolders
    await Directory('${projectDir.path}/source').create(recursive: true);
    await Directory('${projectDir.path}/clips').create(recursive: true);
    await Directory('${projectDir.path}/thumbnails').create(recursive: true);
    await Directory('${projectDir.path}/exports').create(recursive: true);
    
    return projectDir.path;
  }

  Future<String> getProjectSourceDir(String projectId) async {
    final path = await createProjectDirectory(projectId);
    return '$path/source';
  }

  Future<String> getProjectClipsDir(String projectId) async {
    final path = await createProjectDirectory(projectId);
    return '$path/clips';
  }

  Future<String> getProjectThumbnailsDir(String projectId) async {
    final path = await createProjectDirectory(projectId);
    return '$path/thumbnails';
  }

  Future<void> deleteProjectDirectory(String projectId) async {
    final basePath = await getAppStorageBasePath();
    final projectDir = Directory('$basePath/projects/$projectId');
    if (await projectDir.exists()) {
      await projectDir.delete(recursive: true);
    }
  }

  /// Copies an imported file into the app's local storage to ensure offline permanence.
  Future<String> copyVideoToProjectSource(String originalPath, String projectId) async {
    final sourceDir = await getProjectSourceDir(projectId);
    final ext = originalPath.split('.').last;
    final fileName = 'source_video.$ext';
    final destination = '$sourceDir/$fileName';
    
    final file = File(originalPath);
    final newFile = await file.copy(destination);
    return newFile.path;
  }

  Future<String> duplicateProjectDirectory(String oldProjectId, String newProjectId) async {
    final basePath = await getAppStorageBasePath();
    final oldDir = Directory('$basePath/projects/$oldProjectId');
    final newDir = Directory('$basePath/projects/$newProjectId');
    
    if (await oldDir.exists()) {
      await _copyDirectory(oldDir, newDir);
    } else {
      await createProjectDirectory(newProjectId);
    }
    return newDir.path;
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(recursive: false)) {
      if (entity is Directory) {
        final newDirectory = Directory('${destination.path}/${entity.path.split(Platform.pathSeparator).last}');
        await _copyDirectory(entity, newDirectory);
      } else if (entity is File) {
        await entity.copy('${destination.path}/${entity.path.split(Platform.pathSeparator).last}');
      }
    }
  }
}
