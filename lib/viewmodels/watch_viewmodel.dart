import 'package:flutter/foundation.dart';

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

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }
}
