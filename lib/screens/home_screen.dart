import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../banner_lagi_ditonton.dart';
import '../main.dart';
import '../models/watch_item.dart';
import '../viewmodels/watch_viewmodel.dart';
import '../widgets/app_backdrop.dart';
import '../widgets/backup_sheet.dart';
import '../widgets/watch_grid_card.dart';
import 'add_watch_screen.dart';
import 'stats_screen.dart';
import 'watch_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  int _selectedIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = index);
  }

  Future<void> _openAddScreen() async {
    HapticFeedback.selectionClick();
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddWatchScreen()),
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tontonan berhasil disimpan')),
      );
    }
  }

  Future<void> _openDetailScreen(WatchItem item, {String? heroTag}) async {
    final id = item.id;
    if (id == null) return;

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => WatchDetailScreen(itemId: id, heroTag: heroTag),
      ),
    );

    if (result == 'deleted' && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${item.judul}" sudah dihapus')),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan berhasil disimpan')),
      );
    }
  }

  Future<void> _openFilterSheet() {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (_) => const _FilterSortSheet(),
    );
  }

  Future<void> _openBackupSheet() async {
    HapticFeedback.selectionClick();
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => const BackupSheet(),
    );

    if (message != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openPaletteSheet() {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (_) => const _ThemePaletteSheet(),
    );
  }

  Future<void> _handleToggleFavorite(WatchItem item) async {
    final viewModel = context.read<WatchViewModel>();
    final ok = await viewModel.toggleFavorite(item);
    if (!ok && mounted && viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(viewModel.errorMessage!)),
      );
    }
  }

  Future<void> _handleIncrementEpisode(WatchItem item) async {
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? '"${item.judul}" sudah dihapus'
              : (viewModel.errorMessage ?? 'Gagal menghapus data.'),
        ),
      ),
    );
  }

  void _resetSearchAndFilters() {
    _searchController.clear();
    context.read<WatchViewModel>().resetAll();
  }

  /// Serial berstatus 'Sedang Ditonton' yang paling terakhir diubah.
  Widget? _buildBanner(WatchViewModel viewModel) {
    if (viewModel.hasActiveSearchOrFilter) return null;

    WatchItem? item;
    for (final i in viewModel.items) {
      if (i.status != 'Sedang Ditonton' || !i.isSerial) continue;
      if ((i.epsTotal ?? 0) <= 0) continue;
      if (item == null || i.updatedAt.isAfter(item.updatedAt)) item = i;
    }
    if (item == null) return null;

    final terpilih = item;
    final path = terpilih.posterPath;

    return BannerLagiDitonton(
      judul: terpilih.judul,
      ditonton: terpilih.epsSekarang ?? 0,
      total: terpilih.epsTotal!,
      poster: path != null && File(path).existsSync()
          ? FileImage(File(path))
          : null,
      onTap: () => _openDetailScreen(terpilih),
    );
  }

  String _appBarTitle() {
    return switch (_selectedIndex) {
      1 => 'Favorit',
      2 => 'Rekap',
      _ => 'Watched',
    };
  }

  String _appBarCountText(WatchViewModel viewModel) {
    if (_selectedIndex == 1) {
      return '${viewModel.favoriteItems.length} favorit';
    }
    if (viewModel.hasActiveSearchOrFilter) {
      return '${viewModel.filteredItems.length}/${viewModel.items.length} judul';
    }
    return '${viewModel.items.length} judul';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<WatchViewModel>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 600;
        final animatedContent = AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.025),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(_selectedIndex),
            child: _buildTabContent(context, viewModel, isTablet: isTablet),
          ),
        );

        return Scaffold(
          appBar: AppBar(
            title: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _appBarTitle(),
                key: ValueKey<int>(_selectedIndex),
               style: const TextStyle(fontFamily: 'serif', fontSize: 28, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic),
              ),
            ),
            actions: [
              if (isTablet && _selectedIndex != 2)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Center(
                    child: Text(
                      _appBarCountText(viewModel),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Theme.of(context)
                                    .appBarTheme
                                    .foregroundColor
                                    ?.withValues(alpha: 0.90) ??
                                Colors.white.withValues(alpha: 0.90),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Backup & Restore JSON',
                onPressed: _openBackupSheet,
                icon: const Icon(Icons.backup_outlined),
              ),
              IconButton(
                tooltip: 'Pilih warna tema',
                onPressed: _openPaletteSheet,
                icon: const Icon(Icons.palette_outlined),
              ),
              IconButton(
                tooltip: viewModel.isDarkMode
                    ? 'Ganti ke tema terang'
                    : 'Ganti ke tema gelap',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  context.read<WatchViewModel>().toggleTheme();
                },
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns: Tween<double>(begin: 0.72, end: 1.0)
                        .animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    viewModel.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    key: ValueKey<bool>(viewModel.isDarkMode),
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: AppBackdrop(
            child: isTablet
                ? Row(
                    children: [
                      NavigationRail(
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: _selectTab,
                        labelType: NavigationRailLabelType.all,
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.video_library_outlined),
                            selectedIcon: Icon(Icons.video_library_rounded),
                            label: Text('Beranda'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.favorite_border_rounded),
                            selectedIcon: Icon(Icons.favorite_rounded),
                            label: Text('Favorit'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.bar_chart_outlined),
                            selectedIcon: Icon(Icons.bar_chart_rounded),
                            label: Text('Rekap'),
                          ),
                        ],
                      ),
                      const VerticalDivider(width: 1, thickness: 1),
                      Expanded(child: animatedContent),
                    ],
                  )
                : animatedContent,
          ),
          bottomNavigationBar: isTablet
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.video_library_outlined),
                      selectedIcon: Icon(Icons.video_library_rounded),
                      label: 'Beranda',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.favorite_border_rounded),
                      selectedIcon: Icon(Icons.favorite_rounded),
                      label: 'Favorit',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.bar_chart_outlined),
                      selectedIcon: Icon(Icons.bar_chart_rounded),
                      label: 'Rekap',
                    ),
                  ],
                ),
          floatingActionButton: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: _selectedIndex == 2
                ? const SizedBox.shrink(key: ValueKey('fab-hidden'))
                : FloatingActionButton.extended(
                    key: const ValueKey('fab-add'),
                    onPressed: _openAddScreen,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Tambah'),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildTabContent(
    BuildContext context,
    WatchViewModel viewModel, {
    required bool isTablet,
  }) {
    if (_selectedIndex == 2) {
      return const StatsScreen();
    }

    final colorScheme = Theme.of(context).colorScheme;

    if (viewModel.isLoading && viewModel.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage != null && viewModel.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                viewModel.errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: viewModel.loadItems,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedIndex == 1) {
      final favorites = viewModel.favoriteItems;
      if (favorites.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.favorite_border_rounded,
                  size: 52,
                  color: colorScheme.primary.withValues(alpha: 0.78),
                ),
                const SizedBox(height: 14),
                Text(
                  'Belum ada tontonan favorit',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Ketuk ikon hati di poster untuk menandai judul favoritmu.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      }

      return _buildWatchGrid(
        items: favorites,
        isTablet: isTablet,
        topPadding: 8,
        heroPrefix: 'fav',
      );
    }

    // Tab Beranda: cek apakah belum ada data sama sekali di database.
    if (viewModel.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.video_library_outlined,
                size: 52,
                color: colorScheme.primary.withValues(alpha: 0.78),
              ),
              const SizedBox(height: 14),
              Text(
                'Belum ada catatan tontonan',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Ketuk tombol Tambah untuk mulai nyatet film, drakor, anime, atau tontonan lainnya.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final hPadding = isTablet ? 20.0 : 12.0;
    final filtered = viewModel.filteredItems;
    final showActiveBar = viewModel.hasActiveFilters ||
        viewModel.sortOption != WatchSortOption.terbaru;

    return Column(
      children: [
        // Bar pencarian & filter tetap berada di luar kondisi hasil kosong
        // supaya fokus keyboard tidak terputus saat hasil ketikan menjadi 0.
        _SummaryStrip(
          items: viewModel.items,
          padding: EdgeInsets.fromLTRB(hPadding, 6, hPadding, 8),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(hPadding, 0, hPadding, 8),
          child: _SearchAndFilterBar(
            controller: _searchController,
            hasQuery: viewModel.searchQuery.isNotEmpty,
            activeFilterCount: viewModel.activeFilterCount,
            hasCustomSort: viewModel.sortOption != WatchSortOption.terbaru,
            onQueryChanged: (value) =>
                context.read<WatchViewModel>().setSearchQuery(value),
            onClearQuery: () {
              _searchController.clear();
              context.read<WatchViewModel>().setSearchQuery('');
            },
            onOpenFilter: _openFilterSheet,
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: showActiveBar
              ? _ActiveFilterBar(
                  viewModel: viewModel,
                  padding: EdgeInsets.fromLTRB(hPadding, 0, hPadding, 8),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: filtered.isEmpty
                ? KeyedSubtree(
                    key: const ValueKey('home-empty'),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color:
                                  colorScheme.primary.withValues(alpha: 0.72),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Tidak ada tontonan yang cocok',
                              style: Theme.of(context).textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Coba ubah kata kunci pencarian atau longgarkan kombinasi filter.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _resetSearchAndFilters,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Reset pencarian & filter'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : KeyedSubtree(
                    key: const ValueKey('home-grid'),
                    child: _buildWatchGrid(
                      items: filtered,
                      isTablet: isTablet,
                      topPadding: 2,
                      heroPrefix: 'home',
                      header: _buildBanner(viewModel),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildWatchGrid({
    required List<WatchItem> items,
    required bool isTablet,
    required double topPadding,
    required String heroPrefix,
    Widget? header,
  }) {
    return LayoutBuilder(
      builder: (context, gridConstraints) {
        final width = gridConstraints.maxWidth;
        // Hitung jumlah kolom dari lebar area grid (sudah dikurangi rail tablet).
        final crossAxisCount = width >= 860
            ? 4
            : width >= 520
                ? 3
                : 2;
        final hPadding = isTablet ? 20.0 : 12.0;
        final spacing = isTablet ? 14.0 : 10.0;
        final cardWidth =
            (width - (hPadding * 2) - (spacing * (crossAxisCount - 1))) /
                crossAxisCount;
        final posterHeight = cardWidth * 1.25;
        const infoHeight = 128.0;
        final cardHeight = posterHeight + infoHeight;

        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            if (header != null) SliverToBoxAdapter(child: header),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPadding, topPadding, hPadding, 96),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  mainAxisExtent: cardHeight,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    final heroTag = item.id == null
                        ? null
                        : '$heroPrefix-poster-${item.id}';
                    return StaggeredEntrance(
                      index: index,
                      child: WatchGridCard(
                        item: item,
                        heroTag: heroTag,
                        onTap: () => _openDetailScreen(item, heroTag: heroTag),
                        onEdit: () => _openEditScreen(item),
                        onToggleFavorite: () => _handleToggleFavorite(item),
                        onIncrementEpisode: () => _handleIncrementEpisode(item),
                        onDelete: () => _confirmDelete(item),
                      ),
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ThemePaletteSheet extends StatelessWidget {
  const _ThemePaletteSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final viewModel = context.watch<WatchViewModel>();
    final isDark = viewModel.isDarkMode;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.80,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pilih Warna Tema',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilterChip(
                  avatar: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    size: 16,
                  ),
                  label: Text(isDark ? 'Mode Gelap' : 'Mode Terang'),
                  selected: isDark,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    viewModel.toggleTheme();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < AppPaletteSpec.presets.length; i++) ...[
                      _PaletteOptionTile(
                        spec: AppPaletteSpec.presets[i],
                        isDark: isDark,
                        selected: viewModel.paletteIndex == i,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          viewModel.setPaletteIndex(i);
                        },
                      ),
                      if (i < AppPaletteSpec.presets.length - 1)
                        const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Pilihan warna otomatis tersimpan di perangkat ini.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteOptionTile extends StatelessWidget {
  const _PaletteOptionTile({
    required this.spec,
    required this.isDark,
    required this.selected,
    required this.onTap,
  });

  final AppPaletteSpec spec;
  final bool isDark;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final c1 = isDark ? spec.darkChrome : spec.lightChrome;
    final c2 = isDark ? spec.darkBackground : spec.lightBackground;
    final c3 = isDark ? spec.darkSecondary : spec.lightSecondary;

    Widget dot(Color color) => Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: colorScheme.outlineVariant,
              width: 1.2,
            ),
          ),
        );

    return Material(
      color: selected
          ? colorScheme.primary.withValues(alpha: 0.14)
          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.6),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              dot(c1),
              const SizedBox(width: 6),
              dot(c2),
              const SizedBox(width: 6),
              dot(c3),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spec.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      spec.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({
    required this.controller,
    required this.hasQuery,
    required this.activeFilterCount,
    required this.hasCustomSort,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.onOpenFilter,
  });

  final TextEditingController controller;
  final bool hasQuery;
  final int activeFilterCount;
  final bool hasCustomSort;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final VoidCallback onOpenFilter;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasAnyActive = activeFilterCount > 0 || hasCustomSort;

    final borderSide = BorderSide(
      color: colorScheme.outlineVariant.withValues(alpha: 0.8),
    );

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: onQueryChanged,
            decoration: InputDecoration(
              hintText: 'Cari judul atau catatan...',
              isDense: true,
              filled: true,
              fillColor: colorScheme.surface,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: hasQuery
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onClearQuery,
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: borderSide,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: borderSide,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton.filledTonal(
            tooltip: 'Filter & Urutkan',
            onPressed: onOpenFilter,
            style: IconButton.styleFrom(
              backgroundColor: hasAnyActive
                  ? colorScheme.primary.withValues(alpha: 0.18)
                  : colorScheme.surface,
              foregroundColor: hasAnyActive
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: hasAnyActive
                    ? BorderSide(
                        color: colorScheme.primary.withValues(alpha: 0.5),
                      )
                    : borderSide,
              ),
            ),
            icon: Badge(
              isLabelVisible: activeFilterCount > 0,
              label: Text('$activeFilterCount'),
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActiveFilterBar extends StatelessWidget {
  const _ActiveFilterBar({
    required this.viewModel,
    required this.padding,
  });

  final WatchViewModel viewModel;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];

    if (viewModel.sortOption != WatchSortOption.terbaru) {
      chips.add(
        InputChip(
          label: Text('Urut: ${viewModel.sortOption.label}'),
          onDeleted: () => viewModel.setSortOption(WatchSortOption.terbaru),
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    if (viewModel.selectedMediaType != null) {
      chips.add(
        InputChip(
          label: Text(viewModel.selectedMediaType == 'film' ? 'Film' : 'Serial'),
          onDeleted: () => viewModel.setMediaTypeFilter(null),
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    if (viewModel.selectedStatus != null) {
      chips.add(
        InputChip(
          label: Text(viewModel.selectedStatus!),
          onDeleted: () => viewModel.setStatusFilter(null),
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    if (viewModel.selectedOrigin != null) {
      chips.add(
        InputChip(
          label: Text(viewModel.selectedOrigin!),
          onDeleted: () => viewModel.setOriginFilter(null),
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    for (final genre in viewModel.selectedGenres) {
      chips.add(
        InputChip(
          label: Text(genre),
          onDeleted: () => viewModel.toggleGenreFilter(genre),
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          children: [
            ...chips.map(
              (chip) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: chip,
              ),
            ),
            TextButton(
              onPressed: viewModel.resetFilters,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Reset'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSortSheet extends StatelessWidget {
  const _FilterSortSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final viewModel = context.watch<WatchViewModel>();
    final genres = viewModel.availableGenres;
    final canReset = viewModel.hasActiveFilters ||
        viewModel.sortOption != WatchSortOption.terbaru;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
            child: Row(
              children: [
                Text(
                  'Filter & Urutkan',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: canReset ? viewModel.resetFilters : null,
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Urutkan',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: WatchSortOption.values.map((option) {
                      return ChoiceChip(
                        label: Text(option.label),
                        selected: viewModel.sortOption == option,
                        onSelected: (_) => viewModel.setSortOption(option),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Jenis Tontonan',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua'),
                        selected: viewModel.selectedMediaType == null,
                        onSelected: (_) => viewModel.setMediaTypeFilter(null),
                      ),
                      ChoiceChip(
                        label: const Text('Film'),
                        selected: viewModel.selectedMediaType == 'film',
                        onSelected: (_) =>
                            viewModel.setMediaTypeFilter('film'),
                      ),
                      ChoiceChip(
                        label: const Text('Serial'),
                        selected: viewModel.selectedMediaType == 'serial',
                        onSelected: (_) =>
                            viewModel.setMediaTypeFilter('serial'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Status',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua'),
                        selected: viewModel.selectedStatus == null,
                        onSelected: (_) => viewModel.setStatusFilter(null),
                      ),
                      ...WatchItem.statuses.map((status) {
                        return ChoiceChip(
                          label: Text(status),
                          selected: viewModel.selectedStatus == status,
                          onSelected: (_) =>
                              viewModel.setStatusFilter(status),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Asal Tontonan',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua'),
                        selected: viewModel.selectedOrigin == null,
                        onSelected: (_) => viewModel.setOriginFilter(null),
                      ),
                      ...WatchItem.origins.map((origin) {
                        return ChoiceChip(
                          label: Text(origin),
                          selected: viewModel.selectedOrigin == origin,
                          onSelected: (_) =>
                              viewModel.setOriginFilter(origin),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Genre',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  if (genres.isEmpty)
                    Text(
                      'Belum ada genre yang tercatat di daftar tontonanmu.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    )
                  else ...[
                    Text(
                      'Bisa pilih lebih dari satu (judul harus punya semua genre terpilih).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: genres.map((genre) {
                        return FilterChip(
                          label: Text(genre),
                          selected: viewModel.isGenreSelected(genre),
                          onSelected: (_) =>
                              viewModel.toggleGenreFilter(genre),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Tampilkan ${viewModel.filteredItems.length} Tontonan',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({
    required this.items,
    required this.padding,
  });

  final List<WatchItem> items;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final watchingCount =
        items.where((i) => i.status == 'Sedang Ditonton').length;
    final doneCount = items.where((i) => i.status == 'Selesai').length;
    final favCount = items.where((i) => i.isFavorite).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          _StatPill(label: 'Semua', value: '${items.length}'),
          const SizedBox(width: 8),
          _StatPill(label: 'Ditonton', value: '$watchingCount'),
          const SizedBox(width: 8),
          _StatPill(label: 'Selesai', value: '$doneCount'),
          const SizedBox(width: 8),
          _StatPill(label: 'Favorit', value: '$favCount'),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
