import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/watch_item.dart';
import 'app_backdrop.dart';

class WatchGridCard extends StatelessWidget {
  const WatchGridCard({
    super.key,
    required this.item,
    this.heroTag,
    required this.onTap,
    required this.onEdit,
    required this.onToggleFavorite,
    required this.onIncrementEpisode,
    required this.onDelete,
  });

  final WatchItem item;
  final String? heroTag;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onToggleFavorite;
  final VoidCallback onIncrementEpisode;
  final VoidCallback onDelete;

  bool get _canIncrementEpisode {
    if (!item.isSerial) return false;
    final total = item.epsTotal;
    if (total == null || total <= 0) return true;
    return (item.epsSekarang ?? 0) < total;
  }

  String _metaLine() {
    final parts = <String>[
      item.isFilm ? 'Film' : 'Serial',
      item.origin,
    ];
    if (item.isSerial && item.season != null) {
      parts.add('S${item.season}');
    }
    return parts.join(' • ');
  }

  String _footerLabel() {
    if (item.isSerial) {
      final now = item.epsSekarang ?? 0;
      if (item.epsTotal != null && item.epsTotal! > 0) {
        return '$now/${item.epsTotal} ep';
      }
      return 'Ep $now';
    }
    if (item.durasiMenit != null) {
      return '${item.durasiMenit} mnt';
    }
    return item.status;
  }

  Color _statusAccent(ColorScheme colorScheme, bool isDark) {
    return switch (item.status) {
      'Selesai' => isDark ? const Color(0xFFE6BD72) : const Color(0xFF9A6A16),
      'Sedang Ditonton' => colorScheme.primary,
      'Ditunda' => colorScheme.secondary,
      _ => colorScheme.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = _statusAccent(colorScheme, isDark);

    return PressScale(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.28)
                  : const Color(0xFF1F3847).withValues(alpha: 0.08),
              blurRadius: isDark ? 10 : 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: colorScheme.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: colorScheme.outlineVariant
                  .withValues(alpha: isDark ? 0.65 : 0.6),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Poster memenuhi sisa tinggi kartu agar rapi di semua ukuran layar.
              Expanded(
                child: _buildPosterArea(),
              ),
              // Area info dikunci tingginya agar baris tombol & progress sejajar rapi.
              SizedBox(
                height: 128,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  item.judul,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: PopupMenuButton<String>(
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Opsi lainnya',
                                  icon: Icon(
                                    Icons.more_vert_rounded,
                                    size: 18,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      onEdit();
                                    } else if (value == 'delete') {
                                      onDelete();
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem<String>(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit_outlined, size: 18),
                                          SizedBox(width: 8),
                                          Text('Edit'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem<String>(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                          ),
                                          SizedBox(width: 8),
                                          Text('Hapus'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _metaLine(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          if (item.isSerial) ...[
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0,
                                end: item.progressRatio,
                              ),
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, _) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: value,
                                    minHeight: 5,
                                    backgroundColor:
                                        colorScheme.surfaceContainerHighest,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(accent),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 7),
                          ],
                          SizedBox(
                            height: 28,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _footerLabel(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                if (_canIncrementEpisode)
                                  Material(
                                    color: colorScheme.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(99),
                                    child: InkWell(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        onIncrementEpisode();
                                      },
                                      borderRadius: BorderRadius.circular(99),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          '+1 Ep',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      item.status == 'Selesai'
                                          ? 'Selesai'
                                          : item.status == 'Sedang Ditonton'
                                              ? 'Nonton'
                                              : item.status == 'Ingin Ditonton'
                                                  ? 'Rencana'
                                                  : 'Ditunda',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontSize: 10.5,
                                        color: accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPosterArea() {
    final path = item.posterPath;

    Widget posterVisual = (path == null || path.isEmpty)
        ? _PosterFallback(item: item)
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _PosterFallback(item: item),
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

    return Stack(
      fit: StackFit.expand,
      children: [
        posterVisual,
        // Gradasi tipis di atas supaya badge rating & tombol hati selalu terbaca.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 54,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.42),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        // Layer sentuh di atas poster (tetap di bawah tombol favorit).
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap),
          ),
        ),
        if (item.rating > 0)
          Positioned(
            top: 8,
            left: 8,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.56),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFFF5C451),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      item.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          top: 6,
          right: 6,
          child: Material(
            color: Colors.black.withValues(alpha: 0.45),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                onToggleFavorite();
              },
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    item.isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey<bool>(item.isFavorite),
                    size: 18,
                    color: item.isFavorite
                        ? const Color(0xFFFF8375)
                        : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({required this.item});

  final WatchItem item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final startColor = item.isFilm
        ? colorScheme.primary.withValues(alpha: 0.20)
        : colorScheme.secondary.withValues(alpha: 0.22);
    final endColor = colorScheme.surfaceContainerHighest;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [startColor, endColor],
        ),
      ),
      child: Center(
        child: Icon(
          item.isFilm ? Icons.movie_outlined : Icons.tv_outlined,
          size: 38,
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
