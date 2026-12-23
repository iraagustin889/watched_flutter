import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/watch_item.dart';
import '../viewmodels/watch_viewmodel.dart';
import '../widgets/app_backdrop.dart';
import 'add_watch_screen.dart';

class WatchDetailScreen extends StatefulWidget {
  const WatchDetailScreen({
    super.key,
    required this.itemId,
    this.heroTag,
  });

  final int itemId;
  final String? heroTag;

  @override
  State<WatchDetailScreen> createState() => _WatchDetailScreenState();
}

class _WatchDetailScreenState extends State<WatchDetailScreen> {
  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final _catatanController = TextEditingController();
  bool _isEditingCatatan = false;
  bool _isSavingCatatan = false;

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_shortMonths[date.month - 1]} ${date.year}';
  }

  String _formatCompletedAt(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return _formatDate(parsed);
  }

  bool _canIncrementEpisode(WatchItem item) {
    if (!item.isSerial) return false;
    final total = item.epsTotal;
    if (total == null || total <= 0) return true;
    return (item.epsSekarang ?? 0) < total;
  }

  Color _statusAccent(
    String status,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return switch (status) {
      'Selesai' => isDark ? const Color(0xFFE6BD72) : const Color(0xFF9A6A16),
      'Sedang Ditonton' => colorScheme.primary,
      'Ditunda' => colorScheme.secondary,
      _ => colorScheme.onSurfaceVariant,
    };
  }

  String _metaSummary(WatchItem item) {
    final parts = <String>[
      item.isFilm ? 'Film' : 'Serial',
      item.origin,
    ];
    if (item.isFilm && item.durasiMenit != null) {
      parts.add('${item.durasiMenit} mnt');
    } else if (item.isSerial && item.season != null) {
      parts.add('Season ${item.season}');
    }
    return parts.join(' • ');
  }

  String _episodeLabel(WatchItem item) {
    final now = item.epsSekarang ?? 0;
    if (item.epsTotal != null && item.epsTotal! > 0) {
      return '$now / ${item.epsTotal} episode';
    }
    return 'Episode $now';
  }

  void _startEditingCatatan(WatchItem item) {
    _catatanController.text = item.catatan;
    setState(() => _isEditingCatatan = true);
  }

  void _cancelEditingCatatan() {
    FocusScope.of(context).unfocus();
    setState(() => _isEditingCatatan = false);
  }

  Future<void> _saveCatatan(WatchItem item) async {
    if (_isSavingCatatan) return;
    setState(() => _isSavingCatatan = true);

    final viewModel = context.read<WatchViewModel>();
    final ok = await viewModel.updateCatatan(item, _catatanController.text);

    if (!mounted) return;
    setState(() {
      _isSavingCatatan = false;
      if (ok) _isEditingCatatan = false;
    });

    if (ok) {
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan berhasil disimpan')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.errorMessage ?? 'Gagal menyimpan catatan.'),
        ),
      );
    }
  }

  Future<void> _openEditScreen(WatchItem item) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddWatchScreen(existingItem: item),
      ),
    );

    if (updated == true && mounted) {
      if (_isEditingCatatan) {
        setState(() => _isEditingCatatan = false);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan berhasil disimpan')),
      );
    }
  }

  Future<void> _handleToggleFavorite(WatchItem item) async {
    HapticFeedback.lightImpact();
    final viewModel = context.read<WatchViewModel>();
    final ok = await viewModel.toggleFavorite(item);
    if (!ok && mounted && viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(viewModel.errorMessage!)),
      );
    }
  }

  Future<void> _handleStatusChange(WatchItem item, String newStatus) async {
    if (item.status == newStatus) return;
    HapticFeedback.selectionClick();
    final viewModel = context.read<WatchViewModel>();
    final ok = await viewModel.updateStatus(item, newStatus);
    if (!mounted) return;

    if (!ok && viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(viewModel.errorMessage!)),
      );
    }
  }

  Future<void> _handleIncrementEpisode(WatchItem item) async {
    HapticFeedback.selectionClick();
    final viewModel = context.read<WatchViewModel>();
    final updated = await viewModel.incrementEpisode(item);
    if (!mounted) return;

    if (updated == null) {
      if (viewModel.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(viewModel.errorMessage!)),
        );
      }
      return;
    }

    if (updated.status == 'Selesai' && item.status != 'Selesai') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${item.judul}" selesai ditonton!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickCompletedDate(WatchItem item) async {
    final now = DateTime.now();
    final initial = item.completedAt == null
        ? now
        : (DateTime.tryParse(item.completedAt!) ?? now);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Pilih tanggal selesai nonton',
    );
    if (picked == null || !mounted) return;

    final formatted = DateFormat('yyyy-MM-dd').format(picked);
    final viewModel = context.read<WatchViewModel>();
    final ok = await viewModel.updateCompletedAt(item, formatted);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tanggal selesai diubah ke ${_formatDate(picked)}'),
        ),
      );
    } else if (viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(viewModel.errorMessage!)),
      );
    }
  }

  Future<void> _clearCompletedDate(WatchItem item) async {
    final viewModel = context.read<WatchViewModel>();
    final ok = await viewModel.updateCompletedAt(item, null);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal selesai dihapus')),
      );
    } else if (viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(viewModel.errorMessage!)),
      );
    }
  }

  Future<void> _confirmDelete(WatchItem item) async {
    final id = item.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tontonan?'),
        content: Text(
          '"${item.judul}" dan salinan posternya akan dihapus dari perangkat ini.',
        ),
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

    final viewModel = context.read<WatchViewModel>();
    final success = await viewModel.deleteItem(id);

    if (!mounted) return;
    if (success) {
      Navigator.pop(context, 'deleted');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.errorMessage ?? 'Gagal menghapus data.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<WatchViewModel>();
    final item = viewModel.findById(widget.itemId);

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Tontonan')),
        body: const AppBackdrop(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Data tontonan tidak ditemukan atau sudah dihapus.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = _statusAccent(item.status, colorScheme, isDark);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail'),
        actions: [
          IconButton(
            tooltip: item.isFavorite ? 'Hapus dari favorit' : 'Tandai favorit',
            onPressed: () => _handleToggleFavorite(item),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                item.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                key: ValueKey<bool>(item.isFavorite),
                color: item.isFavorite ? const Color(0xFFFF8375) : null,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Edit lengkap',
            onPressed: () => _openEditScreen(item),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opsi lainnya',
            onSelected: (value) {
              if (value == 'edit') {
                _openEditScreen(item);
              } else if (value == 'delete') {
                _confirmDelete(item);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Edit lengkap'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Hapus'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: AppBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            final horizontalPadding = constraints.maxWidth > 860
                ? (constraints.maxWidth - 820) / 2
                : (isWide ? 24.0 : 16.0);

            return ListView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                10,
                horizontalPadding,
                40,
              ),
              children: [
                _buildHeader(context, item, isWide: isWide, accent: accent),
                const SizedBox(height: 20),
                if (!isWide) ...[
                  _buildStatusSection(context, item),
                  const SizedBox(height: 16),
                ],
                if (item.isSerial) ...[
                  _buildProgressCard(context, item, accent: accent),
                  const SizedBox(height: 14),
                ],
                _buildDateCard(context, item),
                const SizedBox(height: 14),
                _buildCatatanCard(context, item),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'Ditambahkan ${_formatDate(item.createdAt)} • Diperbarui ${_formatDate(item.updatedAt)}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WatchItem item, {
    required bool isWide,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final posterWidth = isWide ? 156.0 : 104.0;
    final posterHeight = isWide ? 222.0 : 148.0;
    final genres = item.genreList;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DetailPoster(
          item: item,
          heroTag: widget.heroTag,
          width: posterWidth,
          height: posterHeight,
        ),
        SizedBox(width: isWide ? 20 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.judul,
                style: (isWide
                        ? theme.textTheme.headlineSmall
                        : theme.textTheme.titleLarge)
                    ?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _metaSummary(item),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      item.status,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: item.rating > 0
                            ? colorScheme.secondary
                            : colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.5),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        item.rating > 0
                            ? '${item.rating.toStringAsFixed(1)} / 10'
                            : 'Belum dinilai',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (genres.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: genres.map((genre) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        genre,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              if (isWide) ...[
                const SizedBox(height: 16),
                _buildStatusSection(context, item),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusSection(BuildContext context, WatchItem item) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Status Cepat',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: WatchItem.statuses.map((status) {
            return ChoiceChip(
              label: Text(status),
              selected: item.status == status,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => _handleStatusChange(item, status),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildProgressCard(
    BuildContext context,
    WatchItem item, {
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final canIncrement = _canIncrementEpisode(item);
    final percent = (item.progressRatio * 100).round();

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surface.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progres Episode',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.epsTotal != null && item.epsTotal! > 0
                            ? '${_episodeLabel(item)} ($percent%)'
                            : _episodeLabel(item),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (canIncrement)
                  FilledButton.tonalIcon(
                    onPressed: () => _handleIncrementEpisode(item),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('+1 Ep'),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Tamat',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: item.progressRatio),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 7,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateCard(BuildContext context, WatchItem item) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateText = item.completedAt == null
        ? 'Belum diatur (ketuk untuk pilih tanggal)'
        : '${_formatCompletedAt(item.completedAt!)} (${item.completedAt!})';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surface.withValues(alpha: 0.96),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: ListTile(
        leading: const Icon(Icons.event_available_outlined),
        title: const Text('Tanggal Selesai'),
        subtitle: Text(dateText),
        onTap: () => _pickCompletedDate(item),
        trailing: item.completedAt == null
            ? const Icon(Icons.chevron_right_rounded)
            : IconButton(
                tooltip: 'Hapus tanggal selesai',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => _clearCompletedDate(item),
              ),
      ),
    );
  }

  Widget _buildCatatanCard(BuildContext context, WatchItem item) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasCatatan = item.catatan.trim().isNotEmpty;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surface.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  size: 22,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Catatan & Review',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!_isEditingCatatan)
                  TextButton.icon(
                    onPressed: () => _startEditingCatatan(item),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: Text(hasCatatan ? 'Ubah' : 'Tulis'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _isEditingCatatan
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _catatanController,
                          autofocus: true,
                          minLines: 5,
                          maxLines: 14,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText:
                                'Tulis review panjang, adegan paling ngena, kutipan favorit, atau unek-unek setelah nonton...',
                            filled: true,
                            fillColor: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.4),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: _isSavingCatatan
                                  ? null
                                  : _cancelEditingCatatan,
                              child: const Text('Batal'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: _isSavingCatatan
                                  ? null
                                  : () => _saveCatatan(item),
                              icon: _isSavingCatatan
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                _isSavingCatatan
                                    ? 'Menyimpan...'
                                    : 'Simpan Catatan',
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : hasCatatan
                      ? SelectableText(
                          item.catatan,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.6,
                          ),
                        )
                      : InkWell(
                          onTap: () => _startEditingCatatan(item),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Belum ada catatan atau review. Ketuk di sini untuk mulai menulis kesanmu.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailPoster extends StatelessWidget {
  const _DetailPoster({
    required this.item,
    this.heroTag,
    required this.width,
    required this.height,
  });

  final WatchItem item;
  final String? heroTag;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final path = item.posterPath;

    Widget fallback() => DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                item.isFilm
                    ? colorScheme.primary.withValues(alpha: 0.2)
                    : colorScheme.secondary.withValues(alpha: 0.22),
                colorScheme.surfaceContainerHighest,
              ],
            ),
          ),
          child: Center(
            child: Icon(
              item.isFilm ? Icons.movie_outlined : Icons.tv_outlined,
              size: 40,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
            ),
          ),
        );

    Widget posterVisual = (path == null || path.isEmpty)
        ? fallback()
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback(),
          );

    if (heroTag != null) {
      posterVisual = Hero(
        tag: heroTag!,
        flightShuttleBuilder: (_, _, _, _, toHeroContext) {
          final target = toHeroContext.widget;
          final inner = target is Hero ? target.child : target;
          return ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: inner,
          );
        },
        child: posterVisual,
      );
    }

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: posterVisual,
    );
  }
}
