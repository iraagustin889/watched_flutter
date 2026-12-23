import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/watch_item.dart';
import '../repositories/watch_repository.dart';

enum WatchSortOption {
  terbaru('Terbaru'),
  rating('Rating Tertinggi'),
  progres('Progres'),
  judulAZ('A–Z');

  const WatchSortOption(this.label);
  final String label;
}

class WatchViewModel extends ChangeNotifier {
  WatchViewModel({WatchRepository? repository})
      : _repository = repository ?? WatchRepository();

  final WatchRepository _repository;

  List<WatchItem> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Tema default terang dan diatur manual dari dalam aplikasi.
  bool _isDarkMode = false;
  int _paletteIndex = 0;

  String _searchQuery = '';
  String? _selectedMediaType;
  String? _selectedStatus;
  String? _selectedOrigin;
  Set<String> _selectedGenres = {};
  WatchSortOption _sortOption = WatchSortOption.terbaru;

  List<WatchItem> get items => List.unmodifiable(_items);
  List<WatchItem> get favoriteItems =>
      List.unmodifiable(_items.where((item) => item.isFavorite));
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isDarkMode => _isDarkMode;
  int get paletteIndex => _paletteIndex;

  String get searchQuery => _searchQuery;
  String? get selectedMediaType => _selectedMediaType;
  String? get selectedStatus => _selectedStatus;
  String? get selectedOrigin => _selectedOrigin;
  Set<String> get selectedGenres => Set.unmodifiable(_selectedGenres);
  WatchSortOption get sortOption => _sortOption;

  bool get hasActiveFilters =>
      _selectedMediaType != null ||
      _selectedStatus != null ||
      _selectedOrigin != null ||
      _selectedGenres.isNotEmpty;

  bool get hasActiveSearchOrFilter =>
      _searchQuery.trim().isNotEmpty ||
      hasActiveFilters ||
      _sortOption != WatchSortOption.terbaru;

  int get activeFilterCount {
    var count = 0;
    if (_selectedMediaType != null) count++;
    if (_selectedStatus != null) count++;
    if (_selectedOrigin != null) count++;
    count += _selectedGenres.length;
    return count;
  }

  Future<File> _getSettingsFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'app_settings.json'));
  }

  Future<void> _saveThemeSettings() async {
    try {
      final file = await _getSettingsFile();
      await file.writeAsString(
        jsonEncode({
          'isDarkMode': _isDarkMode,
          'paletteIndex': _paletteIndex,
        }),
      );
    } catch (_) {
      // Pilihan tema tetap berlaku selama sesi berjalan.
    }
  }

  Future<void> loadThemePreference() async {
    try {
      final file = await _getSettingsFile();
      if (!await file.exists()) return;
      final content = await file.readAsString();
      final data = jsonDecode(content);
      if (data is! Map<String, dynamic>) return;

      var changed = false;
      if (data['isDarkMode'] is bool && data['isDarkMode'] != _isDarkMode) {
        _isDarkMode = data['isDarkMode'] as bool;
        changed = true;
      }
      if (data['paletteIndex'] is int) {
        // 0..4 sesuai jumlah preset di AppPaletteSpec.presets.
        final idx = (data['paletteIndex'] as int).clamp(0, 4);
        if (idx != _paletteIndex) {
          _paletteIndex = idx;
          changed = true;
        }
      }
      if (changed) notifyListeners();
    } catch (_) {
      // Tetap pakai tema bawaan jika file pengaturan belum ada / gagal dibaca.
    }
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    await _saveThemeSettings();
  }

  Future<void> setPaletteIndex(int index) async {
    // 0..4 sesuai jumlah preset di AppPaletteSpec.presets.
    final clamped = index.clamp(0, 4);
    if (_paletteIndex == clamped) return;
    _paletteIndex = clamped;
    notifyListeners();
    await _saveThemeSettings();
  }

  /// Mencari item terbaru di memori berdasarkan id untuk halaman Detail.
  WatchItem? findById(int id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Kumpulan genre unik dari seluruh tontonan (diurutkan A-Z).
  /// Penggabungan memakai huruf kecil agar "horor" dan "Horor" tidak dobel.
  List<String> get availableGenres {
    final map = <String, String>{};
    for (final item in _items) {
      for (final genre in item.genreList) {
        map.putIfAbsent(genre.toLowerCase(), () => genre);
      }
    }
    final list = map.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return List.unmodifiable(list);
  }

  /// Daftar hasil pencarian, filter kombinasi, dan pengurutan untuk Beranda.
  List<WatchItem> get filteredItems {
    final query = _searchQuery.trim().toLowerCase();

    final result = _items.where((item) {
      if (query.isNotEmpty) {
        final inTitle = item.judul.toLowerCase().contains(query);
        final inNote = item.catatan.toLowerCase().contains(query);
        if (!inTitle && !inNote) return false;
      }

      if (_selectedMediaType != null && item.mediaType != _selectedMediaType) {
        return false;
      }

      if (_selectedStatus != null && item.status != _selectedStatus) {
        return false;
      }

      if (_selectedOrigin != null && item.origin != _selectedOrigin) {
        return false;
      }

      if (_selectedGenres.isNotEmpty) {
        final itemGenresLower =
            item.genreList.map((g) => g.toLowerCase()).toSet();
        final matchesAllGenres = _selectedGenres.every(
          (selected) => itemGenresLower.contains(selected.toLowerCase()),
        );
        if (!matchesAllGenres) return false;
      }

      return true;
    }).toList();

    result.sort((a, b) {
      switch (_sortOption) {
        case WatchSortOption.terbaru:
          return b.updatedAt.compareTo(a.updatedAt);
        case WatchSortOption.rating:
          final byRating = b.rating.compareTo(a.rating);
          if (byRating != 0) return byRating;
          return b.updatedAt.compareTo(a.updatedAt);
        case WatchSortOption.progres:
          final byProgress = b.progressRatio.compareTo(a.progressRatio);
          if (byProgress != 0) return byProgress;
          final byEp = (b.epsSekarang ?? 0).compareTo(a.epsSekarang ?? 0);
          if (byEp != 0) return byEp;
          return b.updatedAt.compareTo(a.updatedAt);
        case WatchSortOption.judulAZ:
          return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
      }
    });

    return List.unmodifiable(result);
  }

  bool isGenreSelected(String genre) {
    final target = genre.toLowerCase();
    return _selectedGenres.any((g) => g.toLowerCase() == target);
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setMediaTypeFilter(String? value) {
    if (_selectedMediaType == value) return;
    _selectedMediaType = value;
    notifyListeners();
  }

  void setStatusFilter(String? value) {
    if (_selectedStatus == value) return;
    _selectedStatus = value;
    notifyListeners();
  }

  void setOriginFilter(String? value) {
    if (_selectedOrigin == value) return;
    _selectedOrigin = value;
    notifyListeners();
  }

  void toggleGenreFilter(String genre) {
    final normalized = genre.trim();
    if (normalized.isEmpty) return;

    final existingMatch = _selectedGenres.cast<String?>().firstWhere(
          (g) => g!.toLowerCase() == normalized.toLowerCase(),
          orElse: () => null,
        );

    final next = Set<String>.from(_selectedGenres);
    if (existingMatch != null) {
      next.remove(existingMatch);
    } else {
      next.add(normalized);
    }
    _selectedGenres = next;
    notifyListeners();
  }

  void setSortOption(WatchSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  /// Mereset filter kombinasi & urutan (kata kunci pencarian tetap dipertahankan).
  void resetFilters() {
    if (!hasActiveFilters && _sortOption == WatchSortOption.terbaru) return;
    _selectedMediaType = null;
    _selectedStatus = null;
    _selectedOrigin = null;
    _selectedGenres = {};
    _sortOption = WatchSortOption.terbaru;
    notifyListeners();
  }

  /// Mereset kata kunci pencarian, semua filter, dan urutan.
  void resetAll() {
    if (!hasActiveSearchOrFilter) return;
    _searchQuery = '';
    _selectedMediaType = null;
    _selectedStatus = null;
    _selectedOrigin = null;
    _selectedGenres = {};
    _sortOption = WatchSortOption.terbaru;
    notifyListeners();
  }

  Future<void> loadItems() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _repository.getAllItems();
    } catch (e) {
      _errorMessage = 'Gagal memuat data tontonan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addItem(
    WatchItem item, {
    String? pickedPosterPath,
  }) async {
    _errorMessage = null;

    try {
      final saved = await _repository.addItem(
        item,
        pickedPosterPath: pickedPosterPath,
      );
      _items = [saved, ..._items];
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan tontonan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateItem(
    WatchItem item, {
    String? newPickedPosterPath,
    bool removePoster = false,
  }) async {
    _errorMessage = null;

    try {
      final saved = await _repository.updateItem(
        item,
        newPickedPosterPath: newPickedPosterPath,
        removePoster: removePoster,
      );
      _replaceInMemory(saved);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui tontonan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleFavorite(WatchItem item) async {
    if (item.id == null) return false;
    final updated = item.copyWith(
      isFavorite: !item.isFavorite,
      updatedAt: DateTime.now(),
    );
    return updateItem(updated);
  }

  Future<bool> updateStatus(WatchItem item, String newStatus) async {
    if (item.id == null || item.status == newStatus) return false;
    final nextCompletedAt = newStatus == 'Selesai'
        ? (item.completedAt ?? DateFormat('yyyy-MM-dd').format(DateTime.now()))
        : item.completedAt;
    final updated = item.copyWith(
      status: newStatus,
      completedAt: nextCompletedAt,
      updatedAt: DateTime.now(),
    );
    return updateItem(updated);
  }

  Future<bool> updateCatatan(WatchItem item, String catatan) async {
    if (item.id == null) return false;
    final updated = item.copyWith(
      catatan: catatan.trim(),
      updatedAt: DateTime.now(),
    );
    return updateItem(updated);
  }

  Future<bool> updateCompletedAt(WatchItem item, String? completedAt) async {
    if (item.id == null) return false;
    final trimmed = completedAt?.trim();
    final normalized = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    final updated = item.copyWith(
      completedAt: normalized,
      clearCompletedAt: normalized == null,
      updatedAt: DateTime.now(),
    );
    return updateItem(updated);
  }

  /// Menambah 1 episode serial dan langsung menyimpan ke SQLite.
  /// Mengembalikan item terbaru jika sukses, atau null jika tidak berubah/gagal.
  Future<WatchItem?> incrementEpisode(WatchItem item) async {
    if (!item.isSerial || item.id == null) return null;

    final current = item.epsSekarang ?? 0;
    final total = item.epsTotal;
    if (total != null && total > 0 && current >= total) {
      return null;
    }

    final nextEp = current + 1;
    final reachedEnd = total != null && total > 0 && nextEp >= total;

    String nextStatus = item.status;
    String? nextCompletedAt = item.completedAt;

    if (reachedEnd) {
      nextStatus = 'Selesai';
      // Isi tanggal hari ini hanya jika belum pernah diset manual.
      nextCompletedAt ??= DateFormat('yyyy-MM-dd').format(DateTime.now());
    } else if (item.status == 'Ingin Ditonton' || item.status == 'Ditunda') {
      nextStatus = 'Sedang Ditonton';
    }

    final updated = item.copyWith(
      epsSekarang: nextEp,
      status: nextStatus,
      completedAt: nextCompletedAt,
      updatedAt: DateTime.now(),
    );

    final ok = await updateItem(updated);
    return ok ? updated : null;
  }

  Future<bool> deleteItem(int id) async {
    _errorMessage = null;

    try {
      await _repository.deleteItem(id);
      _items = _items.where((item) => item.id != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus tontonan: $e';
      notifyListeners();
      return false;
    }
  }

  void _replaceInMemory(WatchItem updated) {
    final index = _items.indexWhere((i) => i.id == updated.id);
    if (index == -1) return;
    final copy = List<WatchItem>.from(_items);
    copy[index] = updated;
    _items = copy;
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }
}
