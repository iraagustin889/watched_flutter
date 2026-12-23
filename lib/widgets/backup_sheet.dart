import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../services/backup_service.dart';
import '../viewmodels/watch_viewmodel.dart';

class BackupSheet extends StatefulWidget {
  const BackupSheet({super.key});

  @override
  State<BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<BackupSheet> {
  final _backupService = BackupService();
  final _jsonController = TextEditingController();

  bool _isBusy = false;
  bool _isLoadingFiles = true;
  String? _statusMessage;
  bool _statusIsError = false;
  String? _lastSavedPath;

  ParsedBackup? _parsedPreview;
  int _duplicateCount = 0;
  ImportMode _importMode = ImportMode.mergeSkipDuplicates;
  List<({File file, int sizeBytes, DateTime modified})> _savedBackups = [];

  @override
  void initState() {
    super.initState();
    _refreshLocalBackups();
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  void _setStatus(String? message, {bool isError = false}) {
    setState(() {
      _statusMessage = message;
      _statusIsError = isError;
    });
  }

  Future<void> _refreshLocalBackups() async {
    final files = await _backupService.listLocalBackups();
    final entries = <({File file, int sizeBytes, DateTime modified})>[];
    for (final file in files) {
      try {
        final stat = await file.stat();
        entries.add((
          file: file,
          sizeBytes: stat.size,
          modified: stat.modified,
        ));
      } catch (_) {
        // Lewati file jika sudah dipindah/dihapus di luar aplikasi.
      }
    }
    if (!mounted) return;
    setState(() {
      _savedBackups = entries;
      _isLoadingFiles = false;
    });
  }

  Future<void> _handleCopyExport() async {
    setState(() => _isBusy = true);
    try {
      final exported = await _backupService.exportToJson();
      await Clipboard.setData(ClipboardData(text: exported.json));
      if (!mounted) return;
      _setStatus(
        'Backup ${exported.itemCount} tontonan sudah disalin ke clipboard.',
      );
      HapticFeedback.lightImpact();
    } catch (e) {
      if (!mounted) return;
      _setStatus('Gagal menyalin backup: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleSaveFileExport() async {
    setState(() => _isBusy = true);
    try {
      final saved = await _backupService.exportToLocalFile();
      await _refreshLocalBackups();
      if (!mounted) return;
      setState(() => _lastSavedPath = saved.file.path);
      _setStatus(
        'File backup ${saved.itemCount} tontonan berhasil disimpan.',
      );
      HapticFeedback.lightImpact();
    } catch (e) {
      if (!mounted) return;
      _setStatus('Gagal menyimpan file backup: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handlePasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (!mounted) return;
      if (text.isEmpty) {
        _setStatus('Clipboard masih kosong.', isError: true);
        return;
      }
      _jsonController.text = text;
      await _parseAndPreview(text);
    } catch (e) {
      if (!mounted) return;
      _setStatus('Gagal membaca clipboard: $e', isError: true);
    }
  }

  Future<void> _parseAndPreview(String rawText) async {
    setState(() {
      _isBusy = true;
      _parsedPreview = null;
      _duplicateCount = 0;
    });

    try {
      final parsed = _backupService.parseJson(rawText);
      final duplicates = await _backupService.countDuplicates(parsed.rows);
      if (!mounted) return;
      setState(() {
        _parsedPreview = parsed;
        _duplicateCount = duplicates;
        _statusMessage = null;
        _statusIsError = false;
      });
    } on BackupFormatException catch (e) {
      if (!mounted) return;
      _setStatus(e.message, isError: true);
    } catch (e) {
      if (!mounted) return;
      _setStatus('Gagal membaca backup: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleLoadLocalBackup(File file) async {
    setState(() => _isBusy = true);
    try {
      final content = await _backupService.readBackupFile(file);
      if (!mounted) return;
      _jsonController.text = content;
      await _parseAndPreview(content);
    } catch (e) {
      if (!mounted) return;
      _setStatus('Gagal membuka file backup: $e', isError: true);
      setState(() => _isBusy = false);
    }
  }

  Future<void> _handleDeleteLocalBackup(File file) async {
    final name = p.basename(file.path);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus file backup?'),
        content: Text('File "$name" akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _backupService.deleteLocalBackup(file);
      if (_lastSavedPath == file.path) {
        _lastSavedPath = null;
      }
      await _refreshLocalBackups();
      if (!mounted) return;
      _setStatus('File backup dihapus.');
    } catch (e) {
      if (!mounted) return;
      _setStatus('Gagal menghapus file backup: $e', isError: true);
    }
  }

  Future<void> _handleConfirmImport() async {
    final preview = _parsedPreview;
    if (preview == null) return;

    final viewModel = context.read<WatchViewModel>();
    final currentCount = viewModel.items.length;

    if (_importMode == ImportMode.replaceAll && currentCount > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Ganti semua data?'),
          content: Text(
            '$currentCount tontonan saat ini akan dihapus dan diganti dengan '
            '${preview.rows.length} data dari backup. Poster lokal tidak ikut '
            'tersimpan di dalam JSON.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, Ganti'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _isBusy = true);
    try {
      final result = await _backupService.importRows(
        preview.rows,
        mode: _importMode,
      );
      await viewModel.loadItems();
      if (!mounted) return;

      final summary = switch (_importMode) {
        ImportMode.mergeSkipDuplicates =>
          result.insertedCount == 0
              ? 'Semua ${result.skippedDuplicateCount} data sudah ada (0 ditambahkan).'
              : 'Import selesai: ${result.insertedCount} ditambahkan, '
                  '${result.skippedDuplicateCount} duplikat dilewati.',
        ImportMode.appendAll =>
          'Import selesai: ${result.insertedCount} tontonan ditambahkan.',
        ImportMode.replaceAll =>
          'Restore selesai: data diganti menjadi ${result.insertedCount} tontonan.',
      };

      HapticFeedback.mediumImpact();
      Navigator.pop(context, summary);
    } catch (e) {
      if (!mounted) return;
      _setStatus('Import gagal: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  String? _formatExportDate(String? iso) {
    if (iso == null) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return null;
    return DateFormat('dd/MM/yyyy HH:mm').format(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final totalItems = context.watch<WatchViewModel>().items.length;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final preview = _parsedPreview;
    final canExport = !_isBusy && totalItems > 0;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Row(
                children: [
                  Icon(Icons.backup_outlined, color: colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Backup & Restore JSON',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Data teks, episode, rating & tanggal selesai (tanpa poster).',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_statusMessage != null) ...[
                      _StatusBanner(
                        message: _statusMessage!,
                        isError: _statusIsError,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // === SECTION EXPORT ===
                    Text(
                      'Export Backup ($totalItems tontonan)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (totalItems == 0)
                      Text(
                        'Belum ada catatan tontonan untuk di-backup.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: canExport ? _handleCopyExport : null,
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('Salin JSON'),
                          ),
                          OutlinedButton.icon(
                            onPressed:
                                canExport ? _handleSaveFileExport : null,
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: const Text('Simpan File'),
                          ),
                        ],
                      ),
                    if (_lastSavedPath != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.7),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lokasi file terakhir:',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            SelectableText(
                              _lastSavedPath!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontFamily: 'monospace',
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    const Divider(height: 1),
                    const SizedBox(height: 18),

                    // === SECTION IMPORT ===
                    Text(
                      'Import / Restore dari JSON',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _jsonController,
                      minLines: 3,
                      maxLines: 5,
                      onChanged: (_) {
                        if (_parsedPreview != null) {
                          setState(() {
                            _parsedPreview = null;
                            _duplicateCount = 0;
                          });
                        }
                      },
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                      decoration: InputDecoration(
                        hintText: 'Tempel teks JSON backup di sini...',
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.35),
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: colorScheme.outlineVariant,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed:
                              _isBusy ? null : _handlePasteFromClipboard,
                          icon: const Icon(Icons.paste_rounded, size: 18),
                          label: const Text('Tempel'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _isBusy
                              ? null
                              : () => _parseAndPreview(_jsonController.text),
                          icon: const Icon(Icons.fact_check_outlined, size: 18),
                          label: const Text('Cek Data'),
                        ),
                        if (_jsonController.text.isNotEmpty)
                          TextButton(
                            onPressed: _isBusy
                                ? null
                                : () {
                                    _jsonController.clear();
                                    setState(() {
                                      _parsedPreview = null;
                                      _duplicateCount = 0;
                                      _statusMessage = null;
                                    });
                                  },
                            child: const Text('Bersihkan'),
                          ),
                      ],
                    ),

                    if (preview != null) ...[
                      const SizedBox(height: 12),
                      _ImportPreviewCard(
                        preview: preview,
                        duplicateCount: _duplicateCount,
                        exportDateText: _formatExportDate(preview.exportedAt),
                        mode: _importMode,
                        isBusy: _isBusy,
                        onModeChanged: (mode) =>
                            setState(() => _importMode = mode),
                        onConfirm: _handleConfirmImport,
                      ),
                    ],

                    // === SECTION FILE BACKUP LOKAL ===
                    if (!_isLoadingFiles && _savedBackups.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 16),
                      Text(
                        'Backup Tersimpan di Perangkat (${_savedBackups.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final entry in _savedBackups) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.description_outlined,
                                size: 20,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.basename(entry.file.path),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${DateFormat('dd/MM/yyyy HH:mm').format(entry.modified)} '
                                      '• ${_formatFileSize(entry.sizeBytes)}',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: _isBusy
                                    ? null
                                    : () => _handleLoadLocalBackup(entry.file),
                                child: const Text('Muat'),
                              ),
                              IconButton(
                                tooltip: 'Hapus file backup',
                                visualDensity: VisualDensity.compact,
                                onPressed: _isBusy
                                    ? null
                                    : () =>
                                        _handleDeleteLocalBackup(entry.file),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = isError ? colorScheme.error : colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportPreviewCard extends StatelessWidget {
  const _ImportPreviewCard({
    required this.preview,
    required this.duplicateCount,
    required this.exportDateText,
    required this.mode,
    required this.isBusy,
    required this.onModeChanged,
    required this.onConfirm,
  });

  final ParsedBackup preview;
  final int duplicateCount;
  final String? exportDateText;
  final ImportMode mode;
  final bool isBusy;
  final ValueChanged<ImportMode> onModeChanged;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final newCount = preview.rows.length - duplicateCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ditemukan ${preview.rows.length} tontonan valid',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            duplicateCount > 0
                ? '$newCount data baru • $duplicateCount terdeteksi duplikat.'
                : 'Semua data belum ada di daftar saat ini.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (exportDateText != null)
            Text(
              'Tanggal backup: $exportDateText',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          if (preview.skippedInvalidCount > 0)
            Text(
              '${preview.skippedInvalidCount} baris rusak/tanpa judul dilewati.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          const SizedBox(height: 10),
          Text(
            'Mode Import:',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Gabung'),
                selected: mode == ImportMode.mergeSkipDuplicates,
                onSelected: (_) =>
                    onModeChanged(ImportMode.mergeSkipDuplicates),
                visualDensity: VisualDensity.compact,
              ),
              ChoiceChip(
                label: const Text('Tambah semua'),
                selected: mode == ImportMode.appendAll,
                onSelected: (_) => onModeChanged(ImportMode.appendAll),
                visualDensity: VisualDensity.compact,
              ),
              ChoiceChip(
                label: const Text('Ganti semua'),
                selected: mode == ImportMode.replaceAll,
                onSelected: (_) => onModeChanged(ImportMode.replaceAll),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            switch (mode) {
              ImportMode.mergeSkipDuplicates =>
                'Hanya menambahkan judul yang belum ada (berdasarkan judul, jenis & season).',
              ImportMode.appendAll =>
                'Memasukkan seluruh data backup tanpa melewati duplikat.',
              ImportMode.replaceAll =>
                'Menghapus seluruh daftar saat ini lalu menggantinya dengan isi backup.',
            },
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton.icon(
              onPressed: isBusy ? null : onConfirm,
              icon: isBusy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_done_rounded, size: 18),
              label: Text(
                mode == ImportMode.replaceAll
                    ? 'Ganti & Restore Data'
                    : 'Import Sekarang',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
