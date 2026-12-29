import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class TrashService {
  static const String _trashDir = 'trash';
  static final Map<String, File> _cachedFiles = {};
  static final Map<String, File> _trashFiles = {};
  static final Map<String, Timer> _undoTimers = {};
  static bool _loaded = false;

  static Future<File> _indexFile(Directory dir) async =>
      File(path.join(dir.path, 'index.json'));

  static Future<void> _loadIndex(Directory dir) async {
    if (_loaded) return;
    _loaded = true;
    final index = await _indexFile(dir);
    if (!await index.exists()) return;
    try {
      final entries = jsonDecode(await index.readAsString()) as Map<String, dynamic>;
      for (final entry in entries.entries) {
        final trash = File(entry.key);
        if (!await trash.exists()) continue;
        final originalPath = entry.value as String;
        _trashFiles[originalPath] = trash;
        final age = DateTime.now().difference((await trash.stat()).modified);
        if (age >= const Duration(seconds: 8)) {
          await trash.delete();
          _trashFiles.remove(originalPath);
        } else {
          _undoTimers[originalPath] = Timer(
            const Duration(seconds: 8) - age,
            () => permanentlyDelete(originalPath),
          );
        }
      }
    } catch (_) {
      // A damaged index must not prevent the library from opening.
    }
  }

  static Future<void> _saveIndex(Directory dir) async {
    final index = await _indexFile(dir);
    await index.writeAsString(jsonEncode({
      for (final entry in _trashFiles.entries) entry.value.path: entry.key,
    }), flush: true);
  }

  /// Get the trash directory
  static Future<Directory> getTrashDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final trashDir = Directory(path.join(appDir.path, _trashDir));
    
    if (!await trashDir.exists()) {
      await trashDir.create(recursive: true);
    }
    await _loadIndex(trashDir);
    
    return trashDir;
  }

  /// Move a file to trash instead of permanently deleting it
  static Future<String> moveToTrash(File file) async {
    final trashDir = await getTrashDirectory();
    await _loadIndex(trashDir);
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final trashFileName = '${timestamp}_${path.basename(file.path)}';
    final trashPath = path.join(trashDir.path, trashFileName);
    
    // Cache the original file for potential undo
    _cachedFiles[trashPath] = file;
    
    // Copy first, then remove the source. If source removal fails, roll back
    // the copy so callers never report a successful delete while both remain.
    await file.copy(trashPath);
    try {
      await file.delete();
    } catch (_) {
      await File(trashPath).delete();
      rethrow;
    }
    
    // Store the trash file reference
    _trashFiles[file.path] = File(trashPath);
    
    // Set timer to permanently delete after 4 seconds (undo timeout)
    try {
      await _saveIndex(trashDir);
    } catch (_) {
      // Keep the in-memory undo path usable if metadata persistence fails.
    }
    _undoTimers[file.path] = Timer(const Duration(seconds: 8), () {
      permanentlyDelete(file.path);
    });
    
    return trashPath;
  }

  /// Restore a file from trash
  static Future<bool> restoreFromTrash(String originalPath) async {
    final dir = await getTrashDirectory();
    final trashPath = _trashFiles[originalPath];
    
    if (trashPath == null || !await trashPath.exists()) {
      return false;
    }
    if (await File(originalPath).exists()) return false;
    
    // Cancel the undo timer
    _undoTimers[originalPath]?.cancel();
    _undoTimers.remove(originalPath);
    
    try {
      // Copy back to original location
      await trashPath.copy(originalPath);
      
      // Delete from trash
      await trashPath.delete();
      
      // Clean up references
      _trashFiles.remove(originalPath);
      await _saveIndex(dir);
      _cachedFiles.remove(trashPath.path);
      
      // Also clean up original file reference from cache
      _cachedFiles.removeWhere((key, value) => value.path == originalPath);
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Permanently delete a file from trash (call this after undo timeout)
  static Future<void> permanentlyDelete(String originalPath) async {
    final dir = await getTrashDirectory();
    final trashPath = _trashFiles[originalPath];
    
    // Cancel the undo timer if still running
    _undoTimers[originalPath]?.cancel();
    _undoTimers.remove(originalPath);
    
    if (trashPath != null && await trashPath.exists()) {
      await trashPath.delete();
      _trashFiles.remove(originalPath);
      await _saveIndex(dir);
      _cachedFiles.remove(trashPath.path);
    }
    
    // Clean up original file reference from cache to prevent memory leaks
    _cachedFiles.removeWhere((key, value) => value.path == originalPath);
  }

  /// Explicitly empty all trashed files.
  static Future<void> emptyTrash() async {
    // Cancel all pending timers
    for (final timer in _undoTimers.values) {
      timer.cancel();
    }
    _undoTimers.clear();
    
    final trashDir = await getTrashDirectory();
    
    if (await trashDir.exists()) {
      await for (final entity in trashDir.list()) {
        if (entity is File) {
          await entity.delete();
        }
      }
    }
    
    _trashFiles.clear();
    _cachedFiles.clear();
  }

  /// Clean up stale entries from internal maps (call periodically to prevent memory leaks)
  /// This removes entries where the trash file no longer exists
  static Future<void> cleanupStaleEntries() async {
    final dir = await getTrashDirectory();
    await _loadIndex(dir);
    // Clean up trash files map
    final staleTrashKeys = <String>[];
    for (final entry in _trashFiles.entries) {
      if (!await entry.value.exists()) {
        staleTrashKeys.add(entry.key);
      }
    }
    for (final key in staleTrashKeys) {
      _trashFiles.remove(key);
      _undoTimers[key]?.cancel();
      _undoTimers.remove(key);
    }
    await _saveIndex(dir);
    
    // Clean up cached files map
    final staleCacheKeys = <String>[];
    for (final entry in _cachedFiles.entries) {
      if (!await entry.value.exists()) {
        staleCacheKeys.add(entry.key);
      }
    }
    for (final key in staleCacheKeys) {
      _cachedFiles.remove(key);
    }
  }

  /// Get trash file path for a given original path
  static String? getTrashPath(String originalPath) {
    return _trashFiles[originalPath]?.path;
  }
}
