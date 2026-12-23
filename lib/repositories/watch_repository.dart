import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database_helper.dart';
import '../models/watch_item.dart';

class WatchRepository {
  WatchRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  static const String _posterFolderName = 'posters';

  final DatabaseHelper _dbHelper;

  Future<Directory> _getPosterDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final posterDir = Directory(p.join(appDir.path, _posterFolderName));

    if (!await posterDir.exists()) {
      await posterDir.create(recursive: true);
    }

    return posterDir;
  }

  /// Menyalin gambar pilihan user ke folder internal aplikasi
  /// supaya poster tetap aman walau file aslinya dihapus dari galeri.
  Future<String> savePosterLocally(String sourcePath) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('File poster tidak ditemukan', sourcePath);
    }

    final posterDir = await _getPosterDirectory();
    final normalizedDir = p.normalize(posterDir.path);
    final normalizedSource = p.normalize(sourcePath);

    // Kalau file sudah ada di folder internal posters, nggak perlu disalin ulang.
    if (p.isWithin(normalizedDir, normalizedSource)) {
      return normalizedSource;
    }

    final rawExt = p.extension(normalizedSource).toLowerCase();
    final safeExt = rawExt.isEmpty ? '.jpg' : rawExt;
    final fileName = 'poster_${DateTime.now().microsecondsSinceEpoch}$safeExt';
    final targetPath = p.join(posterDir.path, fileName);

    final copiedFile = await sourceFile.copy(targetPath);
    return copiedFile.path;
  }

  Future<void> _deletePosterIfLocal(String? posterPath) async {
    if (posterPath == null || posterPath.trim().isEmpty) return;

    final posterDir = await _getPosterDirectory();
    final normalizedDir = p.normalize(posterDir.path);
    final normalizedTarget = p.normalize(posterPath);

    // Pengaman: hanya hapus file yang memang ada di folder internal posters.
    if (!p.isWithin(normalizedDir, normalizedTarget)) return;

    final file = File(normalizedTarget);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<List<WatchItem>> getAllItems() {
    return _dbHelper.getAllWatchItems();
  }

  Future<WatchItem?> getItemById(int id) {
    return _dbHelper.getWatchItemById(id);
  }

  Future<WatchItem> addItem(
    WatchItem item, {
    String? pickedPosterPath,
  }) async {
    String? savedPosterPath;
    WatchItem itemToSave = item;

    if (pickedPosterPath != null && pickedPosterPath.trim().isNotEmpty) {
      savedPosterPath = await savePosterLocally(pickedPosterPath);
      itemToSave = item.copyWith(posterPath: savedPosterPath);
    }

    try {
      final newId = await _dbHelper.insertWatchItem(itemToSave);
      return itemToSave.copyWith(id: newId);
    } catch (_) {
      // Kalau gagal simpan ke SQLite, bersihkan salinan poster supaya tidak jadi file yatim.
      await _deletePosterIfLocal(savedPosterPath);
      rethrow;
    }
  }

  Future<WatchItem> updateItem(
    WatchItem item, {
    String? newPickedPosterPath,
    bool removePoster = false,
  }) async {
    if (item.id == null) {
      throw ArgumentError('WatchItem id tidak boleh null saat update.');
    }

    final oldPosterPath = item.posterPath;
    String? newlySavedPosterPath;
    WatchItem itemToUpdate = item;

    if (newPickedPosterPath != null && newPickedPosterPath.trim().isNotEmpty) {
      newlySavedPosterPath = await savePosterLocally(newPickedPosterPath);
      itemToUpdate = item.copyWith(posterPath: newlySavedPosterPath);
    } else if (removePoster) {
      itemToUpdate = item.copyWith(clearPosterPath: true);
    }

    try {
      await _dbHelper.updateWatchItem(itemToUpdate);
    } catch (_) {
      if (newlySavedPosterPath != null && newlySavedPosterPath != oldPosterPath) {
        await _deletePosterIfLocal(newlySavedPosterPath);
      }
      rethrow;
    }

    final posterReplaced =
        newlySavedPosterPath != null && newlySavedPosterPath != oldPosterPath;
    if (posterReplaced || removePoster) {
      await _deletePosterIfLocal(oldPosterPath);
    }

    return itemToUpdate;
  }

  Future<void> deleteItem(int id) async {
    final existing = await _dbHelper.getWatchItemById(id);
    await _dbHelper.deleteWatchItem(id);
    await _deletePosterIfLocal(existing?.posterPath);
  }
}
