import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../models/watch_item.dart';
import '../repositories/watch_repository.dart';

class WatchViewModel extends ChangeNotifier {
  WatchViewModel({WatchRepository? repository})
      : _repository = repository ?? WatchRepository();

  final WatchRepository _repository;

  List<WatchItem> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<WatchItem> get items => List.unmodifiable(_items);
  List<WatchItem> get favoriteItems =>
      List.unmodifiable(_items.where((item) => item.isFavorite));
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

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
