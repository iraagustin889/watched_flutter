import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/watch_item.dart';
import '../viewmodels/watch_viewmodel.dart';
import '../widgets/watch_grid_card.dart';
import 'add_watch_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  Future<void> _openAddScreen() async {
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

  String _appBarTitle() {
    return switch (_selectedIndex) {
      1 => 'Favorit',
      2 => 'Rekap',
      _ => 'Watched',
    };
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<WatchViewModel>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 600;
        final content = _buildTabContent(context, viewModel, isTablet: isTablet);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _appBarTitle(),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              if (_selectedIndex != 2)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: Text(
                      _selectedIndex == 1
                          ? '${viewModel.favoriteItems.length} favorit'
                          : '${viewModel.items.length} judul',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ),
            ],
          ),
          body: isTablet
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) {
                        setState(() => _selectedIndex = index);
                      },
                      labelType: NavigationRailLabelType.all,
                      backgroundColor:
                          Theme.of(context).scaffoldBackgroundColor,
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
                    Expanded(child: content),
                  ],
                )
              : content,
          bottomNavigationBar: isTablet
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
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
          floatingActionButton: _selectedIndex == 2
              ? null
              : FloatingActionButton.extended(
                  onPressed: _openAddScreen,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah'),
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
      return _buildStatsPlaceholder(context);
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

    final isFavoriteTab = _selectedIndex == 1;
    final items = isFavoriteTab ? viewModel.favoriteItems : viewModel.items;

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isFavoriteTab
                    ? Icons.favorite_border_rounded
                    : Icons.video_library_outlined,
                size: 52,
                color: colorScheme.primary.withValues(alpha: 0.75),
              ),
              const SizedBox(height: 14),
              Text(
                isFavoriteTab
                    ? 'Belum ada tontonan favorit'
                    : 'Belum ada catatan tontonan',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                isFavoriteTab
                    ? 'Ketuk ikon hati di poster untuk menandai judul favoritmu.'
                    : 'Ketuk tombol Tambah untuk mulai nyatet film, drakor, anime, atau tontonan lainnya.',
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
          slivers: [
            if (!isFavoriteTab)
              SliverToBoxAdapter(
                child: _SummaryStrip(
                  items: viewModel.items,
                  padding: EdgeInsets.fromLTRB(hPadding, 6, hPadding, 12),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                hPadding,
                isFavoriteTab ? 8 : 0,
                hPadding,
                96,
              ),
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
                    return WatchGridCard(
                      item: item,
                      onEdit: () => _openEditScreen(item),
                      onToggleFavorite: () => _handleToggleFavorite(item),
                      onIncrementEpisode: () => _handleIncrementEpisode(item),
                      onDelete: () => _confirmDelete(item),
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

  Widget _buildStatsPlaceholder(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bar_chart_rounded,
              size: 56,
              color: colorScheme.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 14),
            Text(
              'Rekap & Statistik',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Grafik bulanan, perbandingan film vs serial, dan rekap tahun lama akan hadir di Iterasi 4.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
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
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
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
