import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/watch_item.dart';
import '../viewmodels/watch_viewmodel.dart';
import '../widgets/app_backdrop.dart';

class AddWatchScreen extends StatefulWidget {
  const AddWatchScreen({
    super.key,
    this.existingItem,
  });

  final WatchItem? existingItem;

  @override
  State<AddWatchScreen> createState() => _AddWatchScreenState();
}

class _AddWatchScreenState extends State<AddWatchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _judulController = TextEditingController();
  final _genresController = TextEditingController();
  final _durasiController = TextEditingController();
  final _seasonController = TextEditingController();
  final _epsSekarangController = TextEditingController();
  final _epsTotalController = TextEditingController();
  final _catatanController = TextEditingController();

  String _mediaType = 'film';
  String _origin = WatchItem.origins.first;
  String _status = WatchItem.statuses.first;
  double _rating = 0.0;
  bool _isFavorite = false;
  String? _newPickedPosterPath;
  bool _removeExistingPoster = false;
  DateTime? _completedAt;
  bool _isSaving = false;

  bool get _isEditing => widget.existingItem != null;
  bool get _isFilm => _mediaType == 'film';

  bool get _hasExistingPoster {
    final path = widget.existingItem?.posterPath;
    return path != null && path.trim().isNotEmpty;
  }

  /// Alamat poster yang sedang ditampilkan di kotak pratinjau form.
  String? get _displayedPosterPath {
    if (_newPickedPosterPath != null) return _newPickedPosterPath;
    if (_removeExistingPoster) return null;
    return widget.existingItem?.posterPath;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingItem;
    if (existing == null) return;

    _judulController.text = existing.judul;
    _genresController.text = existing.genres;
    _durasiController.text = existing.durasiMenit?.toString() ?? '';
    _seasonController.text = existing.season?.toString() ?? '';
    _epsSekarangController.text = existing.epsSekarang?.toString() ?? '';
    _epsTotalController.text = existing.epsTotal?.toString() ?? '';
    _catatanController.text = existing.catatan;

    _mediaType = existing.mediaType;
    _origin = existing.origin;
    _status = existing.status;
    _rating = existing.rating.clamp(0.0, 10.0).toDouble();
    _isFavorite = existing.isFavorite;

    final rawDate = existing.completedAt;
    if (rawDate != null && rawDate.trim().isNotEmpty) {
      _completedAt = DateTime.tryParse(rawDate);
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _genresController.dispose();
    _durasiController.dispose();
    _seasonController.dispose();
    _epsSekarangController.dispose();
    _epsTotalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration(
    BuildContext context,
    String label, {
    String? hint,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: colorScheme.surface.withValues(alpha: 0.92),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Future<void> _pickPoster() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _newPickedPosterPath = picked.path;
        _removeExistingPoster = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka galeri: $e')),
      );
    }
  }

  void _handleRemovePoster() {
    setState(() {
      _newPickedPosterPath = null;
      if (_hasExistingPoster) {
        _removeExistingPoster = true;
      }
    });
  }

  Future<void> _pickCompletedDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _completedAt ?? now,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Pilih tanggal selesai nonton',
    );
    if (picked == null || !mounted) return;
    setState(() => _completedAt = picked);
  }

  int? _parseOptionalInt(TextEditingController controller) {
    final raw = controller.text.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  String _cleanGenres(String raw) {
    return raw
        .split(',')
        .map((g) => g.trim())
        .where((g) => g.isNotEmpty)
        .join(', ');
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final existing = widget.existingItem;
    final now = DateTime.now();
    final completedAtText = _completedAt == null
        ? null
        : DateFormat('yyyy-MM-dd').format(_completedAt!);

    // Bangun WatchItem baru langsung supaya field yang tidak relevan
    // (mis. episode saat diubah jadi film) ikut bersih menjadi null di memori.
    final itemData = WatchItem(
      id: existing?.id,
      judul: _judulController.text.trim(),
      mediaType: _mediaType,
      origin: _origin,
      genres: _cleanGenres(_genresController.text),
      status: _status,
      season: _isFilm ? null : _parseOptionalInt(_seasonController),
      epsSekarang: _isFilm ? null : _parseOptionalInt(_epsSekarangController),
      epsTotal: _isFilm ? null : _parseOptionalInt(_epsTotalController),
      durasiMenit: _isFilm ? _parseOptionalInt(_durasiController) : null,
      rating: _rating,
      catatan: _catatanController.text.trim(),
      isFavorite: _isFavorite,
      posterPath: existing?.posterPath,
      completedAt: completedAtText,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    final viewModel = context.read<WatchViewModel>();
    final bool success;

    if (existing != null) {
      success = await viewModel.updateItem(
        itemData,
        newPickedPosterPath: _newPickedPosterPath,
        removePoster: _removeExistingPoster && _newPickedPosterPath == null,
      );
    } else {
      success = await viewModel.addItem(
        itemData,
        pickedPosterPath: _newPickedPosterPath,
      );
    }

    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.errorMessage ?? 'Gagal menyimpan data.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateLabel = _completedAt == null
        ? 'Belum diatur (bisa isi tanggal lama, mis. 2025)'
        : DateFormat('yyyy-MM-dd').format(_completedAt!);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Tontonan' : 'Tambah Tontonan'),
      ),
      body: AppBackdrop(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              _buildPosterSection(colorScheme),
              const SizedBox(height: 16),
              TextFormField(
                controller: _judulController,
                textCapitalization: TextCapitalization.words,
                decoration: _fieldDecoration(
                  context,
                  'Judul *',
                  hint: 'Mis. Pengabdi Setan / Moving',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Jenis Tontonan',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'film',
                    label: Text('Film'),
                    icon: Icon(Icons.movie_outlined),
                  ),
                  ButtonSegment(
                    value: 'serial',
                    label: Text('Serial'),
                    icon: Icon(Icons.tv_outlined),
                  ),
                ],
                selected: {_mediaType},
                onSelectionChanged: (selection) {
                  HapticFeedback.selectionClick();
                  setState(() => _mediaType = selection.first);
                },
              ),
              const SizedBox(height: 16),
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (currentChild, previousChildren) {
                    return Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        ...previousChildren,
                        if (currentChild != null) currentChild,
                      ],
                    );
                  },
                  child: _isFilm
                      ? KeyedSubtree(
                          key: const ValueKey('mode-film'),
                          child: TextFormField(
                            controller: _durasiController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: _fieldDecoration(
                              context,
                              'Durasi (menit)',
                              hint: 'Mis. 118',
                            ),
                          ),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('mode-serial'),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _seasonController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: _fieldDecoration(
                                    context,
                                    'Season',
                                    hint: '1',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _epsSekarangController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: _fieldDecoration(
                                    context,
                                    'Eps skrg',
                                    hint: '0',
                                  ),
                                  validator: (_) {
                                    final now = _parseOptionalInt(
                                      _epsSekarangController,
                                    );
                                    final total = _parseOptionalInt(
                                      _epsTotalController,
                                    );
                                    if (now != null &&
                                        total != null &&
                                        now > total) {
                                      return '> total';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _epsTotalController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: _fieldDecoration(
                                    context,
                                    'Total eps',
                                    hint: '16',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Asal Tontonan',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: WatchItem.origins.map((origin) {
                  return ChoiceChip(
                    label: Text(origin),
                    selected: _origin == origin,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _origin = origin);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _genresController,
                decoration: _fieldDecoration(
                  context,
                  'Genre (pisahkan dengan koma)',
                  hint: 'Mis. Horor, Thriller',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Status',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: WatchItem.statuses.map((status) {
                  return ChoiceChip(
                    label: Text(status),
                    selected: _status == status,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _status = status);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                color: colorScheme.surface.withValues(alpha: 0.94),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('Tanggal Selesai'),
                  subtitle: Text(dateLabel),
                  onTap: _pickCompletedDate,
                  trailing: _completedAt == null
                      ? null
                      : IconButton(
                          tooltip: 'Hapus tanggal',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _completedAt = null),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Rating',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const Spacer(),
                  Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_rating.toStringAsFixed(1)} / 10',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
              Slider(
                value: _rating,
                min: 0,
                max: 10,
                divisions: 20,
                label: _rating.toStringAsFixed(1),
                onChanged: (value) => setState(() => _rating = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tandai sebagai favorit'),
                secondary: Icon(
                  _isFavorite ? Icons.favorite_rounded : Icons.favorite_border,
                  color: _isFavorite ? const Color(0xFFFF8375) : null,
                ),
                value: _isFavorite,
                onChanged: (value) => setState(() => _isFavorite = value),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _catatanController,
                maxLines: 4,
                minLines: 3,
                decoration: _fieldDecoration(
                  context,
                  'Catatan / Review Singkat',
                  hint:
                      'Kesan pertama, adegan favorit, atau sinopsis singkat...',
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _isSaving
                        ? 'Menyimpan...'
                        : (_isEditing
                            ? 'Simpan Perubahan'
                            : 'Simpan Tontonan'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPosterSection(ColorScheme colorScheme) {
    final displayedPath = _displayedPosterPath;
    final canRestoreOldPoster = _hasExistingPoster &&
        _removeExistingPoster &&
        _newPickedPosterPath == null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        PressScale(
          child: InkWell(
            onTap: _pickPoster,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 96,
              height: 136,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.8),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: displayedPath == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 28,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Poster',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    )
                  : Image.file(
                      File(displayedPath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Poster Offline',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? 'Biarkan saja kalau tidak mau mengganti poster lama.'
                    : 'Gambar dari galeri otomatis disalin ke penyimpanan aplikasi, jadi aman walau aslinya dihapus.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickPoster,
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(displayedPath == null ? 'Pilih' : 'Ganti'),
                  ),
                  if (displayedPath != null)
                    TextButton(
                      onPressed: _handleRemovePoster,
                      child: const Text('Hapus'),
                    ),
                  if (canRestoreOldPoster)
                    TextButton(
                      onPressed: () =>
                          setState(() => _removeExistingPoster = false),
                      child: const Text('Pakai poster lama'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
