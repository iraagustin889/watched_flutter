import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database_helper.dart';

typedef BackupRow = Map<String, Object?>;

enum ImportMode {
  mergeSkipDuplicates,
  appendAll,
  replaceAll,
}

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ParsedBackup {
  const ParsedBackup({
    required this.rows,
    this.exportedAt,
    this.schemaVersion,
    this.skippedInvalidCount = 0,
  });

  final List<BackupRow> rows;
  final String? exportedAt;
  final int? schemaVersion;
  final int skippedInvalidCount;
}

class BackupSaveResult {
  const BackupSaveResult({
    required this.file,
    required this.itemCount,
  });

  final File file;
  final int itemCount;
}

class ImportResult {
  const ImportResult({
    required this.insertedCount,
    required this.skippedDuplicateCount,
    required this.deletedPreviousCount,
  });

  final int insertedCount;
  final int skippedDuplicateCount;
  final int deletedPreviousCount;
}

class BackupService {
  BackupService({DatabaseHelper? databaseHelper})
      : _dbHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  static const int currentSchemaVersion = 1;
  static const String _backupPrefix = 'watched_backup_';

  Future<Directory> _getBackupDirectory() async {
    final baseDir = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(baseDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  /// Menghasilkan string JSON rapi dari seluruh isi tabel watch_items.
  /// Kolom `id` dan `poster_path` sengaja tidak diikutkan agar aman saat
  /// dipindahkan antar perangkat (tablet <-> HP).
  Future<({String json, int itemCount})> exportToJson() async {
    final db = await _dbHelper.database;
    final rawRows = await db.query(
      DatabaseHelper.tableWatchItems,
      orderBy: 'updated_at DESC',
    );

    final exportItems = rawRows.map((row) {
      return <String, Object?>{
        'judul': row['judul'],
        'media_type': row['media_type'],
        'origin': row['origin'],
        'genres': row['genres'] ?? '',
        'status': row['status'],
        'season': row['season'],
        'eps_sekarang': row['eps_sekarang'],
        'eps_total': row['eps_total'],
        'durasi_menit': row['durasi_menit'],
        'rating': row['rating'] ?? 0.0,
        'catatan': row['catatan'] ?? '',
        'is_favorite': row['is_favorite'] ?? 0,
        'completed_at': row['completed_at'],
        'created_at': row['created_at'],
        'updated_at': row['updated_at'],
      };
    }).toList();

    final payload = <String, Object?>{
      'app': 'watched',
      'schema_version': currentSchemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'item_count': exportItems.length,
      'items': exportItems,
    };

    const encoder = JsonEncoder.withIndent('  ');
    return (json: encoder.convert(payload), itemCount: exportItems.length);
  }

  Future<BackupSaveResult> exportToLocalFile() async {
    final exported = await exportToJson();
    final dir = await _getBackupDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(p.join(dir.path, '$_backupPrefix$stamp.json'));
    await file.writeAsString(exported.json);
    return BackupSaveResult(file: file, itemCount: exported.itemCount);
  }

  Future<List<File>> listLocalBackups() async {
    try {
      final dir = await _getBackupDirectory();
      final entities = await dir.list().toList();
      final files = entities.whereType<File>().where((file) {
        final name = p.basename(file.path);
        return name.startsWith(_backupPrefix) && name.endsWith('.json');
      }).toList();

      // Nama file memuat timestamp yyyyMMdd_HHmmss, jadi urut Z->A = terbaru dulu.
      files.sort((a, b) => b.path.compareTo(a.path));
      return files;
    } catch (_) {
      return const [];
    }
  }

  Future<String> readBackupFile(File file) => file.readAsString();

  Future<void> deleteLocalBackup(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Memvalidasi dan merapikan JSON hasil export (mendukung format objek
  /// `{ "items": [...] }` maupun array langsung `[...]`).
  ParsedBackup parseJson(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      throw const BackupFormatException('Teks JSON masih kosong.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      throw const BackupFormatException(
        'Format JSON tidak valid. Pastikan seluruh isi backup tersalin lengkap.',
      );
    }

    List<Object?> rawItems;
    String? exportedAt;
    int? schemaVersion;

    if (decoded is Map<String, dynamic>) {
      final itemsNode = decoded['items'];
      if (itemsNode is! List) {
        throw const BackupFormatException(
          'JSON tidak memiliki daftar "items". Pastikan berasal dari backup Watched.',
        );
      }
      rawItems = itemsNode.cast<Object?>();
      if (decoded['exported_at'] is String) {
        exportedAt = decoded['exported_at'] as String;
      }
      if (decoded['schema_version'] is num) {
        schemaVersion = (decoded['schema_version'] as num).toInt();
      }
    } else if (decoded is List) {
      rawItems = decoded.cast<Object?>();
    } else {
      throw const BackupFormatException(
        'Struktur JSON tidak dikenali. Gunakan objek backup atau array data.',
      );
    }

    if (rawItems.isEmpty) {
      throw const BackupFormatException('Daftar "items" di JSON masih kosong.');
    }

    final validRows = <BackupRow>[];
    var skippedInvalid = 0;

    for (final entry in rawItems) {
      final sanitized = _sanitizeRow(entry);
      if (sanitized == null) {
        skippedInvalid++;
        continue;
      }
      validRows.add(sanitized);
    }

    if (validRows.isEmpty) {
      throw const BackupFormatException(
        'Tidak ada data tontonan valid yang bisa diimpor.',
      );
    }

    return ParsedBackup(
      rows: validRows,
      exportedAt: exportedAt,
      schemaVersion: schemaVersion,
      skippedInvalidCount: skippedInvalid,
    );
  }

  static String duplicateKey(BackupRow row) {
    final title = (row['judul'] as String? ?? '').trim().toLowerCase();
    final type = (row['media_type'] as String? ?? 'film').trim().toLowerCase();
    final season = (row['season'] as int?) ?? 0;
    return '$title|$type|$season';
  }

  Future<int> countDuplicates(List<BackupRow> incomingRows) async {
    final db = await _dbHelper.database;
    final existing = await db.query(
      DatabaseHelper.tableWatchItems,
      columns: ['judul', 'media_type', 'season'],
    );
    final existingKeys = existing.map(duplicateKey).toSet();

    var duplicates = 0;
    final seenInBatch = <String>{};
    for (final row in incomingRows) {
      final key = duplicateKey(row);
      if (existingKeys.contains(key) || seenInBatch.contains(key)) {
        duplicates++;
      } else {
        seenInBatch.add(key);
      }
    }
    return duplicates;
  }

  /// Menyimpan baris hasil parsing secara atomik dalam satu transaksi SQLite.
  Future<ImportResult> importRows(
    List<BackupRow> rows, {
    required ImportMode mode,
  }) async {
    final db = await _dbHelper.database;

    return db.transaction((txn) async {
      var deletedPrevious = 0;
      var inserted = 0;
      var skipped = 0;

      final existingKeys = <String>{};
      if (mode == ImportMode.replaceAll) {
        deletedPrevious = await txn.delete(DatabaseHelper.tableWatchItems);
      } else if (mode == ImportMode.mergeSkipDuplicates) {
        final existing = await txn.query(
          DatabaseHelper.tableWatchItems,
          columns: ['judul', 'media_type', 'season'],
        );
        existingKeys.addAll(existing.map(duplicateKey));
      }

      for (final row in rows) {
        if (mode == ImportMode.mergeSkipDuplicates) {
          final key = duplicateKey(row);
          if (existingKeys.contains(key)) {
            skipped++;
            continue;
          }
          existingKeys.add(key);
        }

        await txn.insert(
          DatabaseHelper.tableWatchItems,
          BackupRow.from(row),
        );
        inserted++;
      }

      return ImportResult(
        insertedCount: inserted,
        skippedDuplicateCount: skipped,
        deletedPreviousCount: deletedPrevious,
      );
    });
  }

  BackupRow? _sanitizeRow(Object? raw) {
    if (raw is! Map) return null;

    final judul = _toTrimmedString(raw['judul']);
    if (judul.isEmpty) return null;

    final rawMediaType = _toTrimmedString(raw['media_type']).toLowerCase();
    final mediaType = rawMediaType == 'serial' ? 'serial' : 'film';

    final origin = _toTrimmedString(raw['origin']);
    final status = _toTrimmedString(raw['status']);
    final genres = _toGenresString(raw['genres']);

    final nowIso = DateTime.now().toIso8601String();
    final createdAt = _toIsoString(raw['created_at']) ?? nowIso;
    final updatedAt = _toIsoString(raw['updated_at']) ?? createdAt;

    final completedRaw = _toTrimmedString(raw['completed_at']);
    final completedAt = completedRaw.isEmpty ? null : completedRaw;

    return <String, Object?>{
      'judul': judul,
      'media_type': mediaType,
      'origin': origin.isEmpty ? 'Lainnya' : origin,
      'genres': genres,
      'status': status.isEmpty ? 'Ingin Ditonton' : status,
      'season': _toNullableInt(raw['season']),
      'eps_sekarang': _toNullableInt(raw['eps_sekarang']),
      'eps_total': _toNullableInt(raw['eps_total']),
      'durasi_menit': _toNullableInt(raw['durasi_menit']),
      'rating': _toDouble(raw['rating']),
      'catatan': _toTrimmedString(raw['catatan']),
      'is_favorite': _toSqliteBool(raw['is_favorite']),
      'poster_path': null,
      'completed_at': completedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  static String _toTrimmedString(Object? value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  static String _toGenresString(Object? value) {
    if (value is List) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .join(', ');
    }
    return _toTrimmedString(value);
  }

  static int? _toNullableInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static double _toDouble(Object? value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim()) ?? 0.0;
  }

  static int _toSqliteBool(Object? value) {
    if (value is bool) return value ? 1 : 0;
    if (value is num) return value != 0 ? 1 : 0;
    final text = value?.toString().trim().toLowerCase() ?? '';
    return (text == '1' || text == 'true') ? 1 : 0;
  }

  static String? _toIsoString(Object? value) {
    final text = _toTrimmedString(value);
    if (text.isEmpty) return null;
    final parsed = DateTime.tryParse(text);
    return parsed?.toIso8601String();
  }
}
