import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/watch_item.dart';
import '../models/watch_stats.dart';
import '../viewmodels/watch_viewmodel.dart';
import 'watch_detail_screen.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  static const int _minYear = 1990;

  StatsPeriodMode _mode = StatsPeriodMode.semua;
  late int _selectedYear;
  late int _selectedMonth;
  late DateTimeRange _customRange;
  bool _showAllUndated = false;
  bool _showAllPeriodItems = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _customRange = DateTimeRange(
      start: DateTime(now.year, 1, 1),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  int get _maxYear => DateTime.now().year + 1;

  void _stepYear(int delta) {
    final next = _selectedYear + delta;
    if (next < _minYear || next > _maxYear) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedYear = next;
      _showAllPeriodItems = false;
    });
  }

  void _stepMonth(int delta) {
    var year = _selectedYear;
    var month = _selectedMonth + delta;
    if (month < 1) {
      month = 12;
      year--;
    } else if (month > 12) {
      month = 1;
      year++;
    }
    if (year < _minYear || year > _maxYear) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedYear = year;
      _selectedMonth = month;
      _showAllPeriodItems = false;
    });
  }

  Future<void> _pickYearQuick(WatchStats stats) async {
    final nowYear = DateTime.now().year;
    final years = <int>{
      ...stats.availableYears,
      _selectedYear,
      nowYear,
      nowYear - 1,
      nowYear - 2,
    }.where((y) => y >= _minYear && y <= _maxYear).toList()
      ..sort((a, b) => b.compareTo(a));

    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 420),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Tahun Rekap',
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Gunakan panah kiri/kanan di layar rekap untuk tahun di luar daftar ini.',
                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                      color:
                          Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: years.map((year) {
                  return ChoiceChip(
                    label: Text('$year'),
                    selected: year == _selectedYear,
                    onSelected: (_) => Navigator.pop(sheetContext, year),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _selectedYear = picked;
      _showAllPeriodItems = false;
    });
  }

  Future<void> _pickMonthYearQuick() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 420),
      builder: (sheetContext) {
        var tempYear = _selectedYear;
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'Pilih Bulan',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Tahun sebelumnya',
                        onPressed: tempYear <= _minYear
                            ? null
                            : () => setModalState(() => tempYear--),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        '$tempYear',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tahun berikutnya',
                        onPressed: tempYear >= _maxYear
                            ? null
                            : () => setModalState(() => tempYear++),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.35,
                    ),
                    itemBuilder: (_, index) {
                      final month = index + 1;
                      final isSelected =
                          tempYear == _selectedYear && month == _selectedMonth;
                      final label = WatchStats.shortMonths[index];
                      if (isSelected) {
                        return FilledButton(
                          onPressed: () => Navigator.pop(
                            sheetContext,
                            DateTime(tempYear, month),
                          ),
                          child: Text(label),
                        );
                      }
                      return OutlinedButton(
                        onPressed: () => Navigator.pop(
                          sheetContext,
                          DateTime(tempYear, month),
                        ),
                        child: Text(label),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _selectedYear = picked.year;
      _selectedMonth = picked.month;
      _showAllPeriodItems = false;
    });
  }

  Future<void> _pickDateRange() async {
    final firstDate = DateTime(_minYear, 1, 1);
    final lastDate = DateTime(_maxYear, 12, 31);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDateRange: _customRange,
      helpText: 'Pilih rentang tanggal selesai',
      saveText: 'Terapkan',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _customRange = picked;
      _showAllPeriodItems = false;
    });
  }

  Future<void> _editCompletedDate(WatchItem item) async {
    final now = DateTime.now();
    final existingDate = WatchStats.parseCompletedDate(item.completedAt);
    final initial = existingDate ?? DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(_minYear, 1, 1),
      lastDate: DateTime(_maxYear, 12, 31),
      helpText: 'Atur tanggal selesai "${item.judul}"',
    );
    if (picked == null || !mounted) return;

    final formatted = DateFormat('yyyy-MM-dd').format(picked);
    final viewModel = context.read<WatchViewModel>();
    final ok = await viewModel.updateCompletedAt(item, formatted);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Tanggal "${item.judul}" diatur ke ${WatchStats.formatDate(picked)}'
              : (viewModel.errorMessage ?? 'Gagal mengubah tanggal selesai.'),
        ),
      ),
    );
  }

  Future<void> _openDetail(WatchItem item, {String? heroTag}) async {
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

  void _jumpToMonth(int year, int month) {
    HapticFeedback.selectionClick();
    setState(() {
      _mode = StatsPeriodMode.bulan;
      _selectedYear = year;
      _selectedMonth = month;
      _showAllPeriodItems = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<WatchViewModel>();
    final colorScheme = Theme.of(context).colorScheme;

    if (viewModel.isLoading && viewModel.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bar_chart_rounded,
                size: 56,
                color: colorScheme.primary.withValues(alpha: 0.72),
              ),
              const SizedBox(height: 14),
              Text(
                'Belum ada data untuk direkap',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Tambahkan film atau serial di tab Beranda dulu supaya statistik dan grafikmu muncul di sini.',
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

    final stats = WatchStats.compute(
      allItems: viewModel.items,
      mode: _mode,
      selectedYear: _selectedYear,
      selectedMonth: _selectedMonth,
      rangeStart: _customRange.start,
      rangeEnd: _customRange.end,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final isTwoColumnBreakdown = maxWidth >= 680;
        final isFourMetricRow = maxWidth >= 600;
        final horizontalPadding = maxWidth > 860
            ? (maxWidth - 820) / 2
            : (maxWidth >= 600 ? 24.0 : 14.0);

        final statsContentKey =
            '${_mode.name}-${stats.periodLabel}-${stats.totalCount == 0}';

        return ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            6,
            horizontalPadding,
            40,
          ),
          children: [
            _buildPeriodControlCard(context, stats),
            const SizedBox(height: 10),
            _CollectionStatusStrip(stats: stats),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: KeyedSubtree(
                key: ValueKey<String>(statsContentKey),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (stats.totalCount == 0)
                      _buildEmptyPeriodCard(context, stats)
                    else ...[
                      _buildMetricCards(
                        context,
                        stats,
                        fourInRow: isFourMetricRow,
                      ),
                      const SizedBox(height: 14),
                      _FilmVsSerialCard(stats: stats),
                      if (stats.chartBuckets.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _ActivityBarChartCard(
                          stats: stats,
                          onSelectMonth: _jumpToMonth,
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (isTwoColumnBreakdown)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _RankedBreakdownCard(
                                title: 'Top Genre',
                                icon: Icons.local_offer_outlined,
                                emptyText: 'Belum ada genre di periode ini.',
                                items: stats.topGenres,
                                total: stats.totalCount,
                                barColor: colorScheme.secondary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _RankedBreakdownCard(
                                title: 'Asal Tontonan',
                                icon: Icons.public_rounded,
                                emptyText:
                                    'Belum ada data asal di periode ini.',
                                items: stats.originCounts,
                                total: stats.totalCount,
                                barColor: colorScheme.primary,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _RankedBreakdownCard(
                          title: 'Top Genre',
                          icon: Icons.local_offer_outlined,
                          emptyText: 'Belum ada genre di periode ini.',
                          items: stats.topGenres,
                          total: stats.totalCount,
                          barColor: colorScheme.secondary,
                        ),
                        const SizedBox(height: 14),
                        _RankedBreakdownCard(
                          title: 'Asal Tontonan',
                          icon: Icons.public_rounded,
                          emptyText: 'Belum ada data asal di periode ini.',
                          items: stats.originCounts,
                          total: stats.totalCount,
                          barColor: colorScheme.primary,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            if (stats.undatedCompletedItems.isNotEmpty) ...[
              const SizedBox(height: 14),
              _buildUndatedSection(context, stats),
            ],
            if (stats.itemsInPeriod.isNotEmpty) ...[
              const SizedBox(height: 14),
              _buildPeriodItemsCard(context, stats),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPeriodControlCard(BuildContext context, WatchStats stats) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<StatsPeriodMode>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              segments: StatsPeriodMode.values
                  .map(
                    (mode) => ButtonSegment<StatsPeriodMode>(
                      value: mode,
                      label: Text(
                        mode.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              selected: {_mode},
              onSelectionChanged: (selection) {
                HapticFeedback.selectionClick();
                setState(() {
                  _mode = selection.first;
                  _showAllPeriodItems = false;
                });
              },
            ),
            const SizedBox(height: 10),
            switch (_mode) {
              StatsPeriodMode.semua => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Menampilkan semua tontonan selesai & yang sudah bertanggal.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              StatsPeriodMode.tahun => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Tahun sebelumnya',
                      onPressed:
                          _selectedYear <= _minYear ? null : () => _stepYear(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    TextButton.icon(
                      onPressed: () => _pickYearQuick(stats),
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text(
                        '$_selectedYear',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tahun berikutnya',
                      onPressed:
                          _selectedYear >= _maxYear ? null : () => _stepYear(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              StatsPeriodMode.bulan => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Bulan sebelumnya',
                      onPressed: (_selectedYear <= _minYear &&
                              _selectedMonth == 1)
                          ? null
                          : () => _stepMonth(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    TextButton.icon(
                      onPressed: _pickMonthYearQuick,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(
                        stats.periodLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Bulan berikutnya',
                      onPressed: (_selectedYear >= _maxYear &&
                              _selectedMonth == 12)
                          ? null
                          : () => _stepMonth(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              StatsPeriodMode.rentang => OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range_outlined, size: 18),
                  label: Text(
                    stats.periodLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            },
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPeriodCard(BuildContext context, WatchStats stats) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 42,
              color: colorScheme.primary.withValues(alpha: 0.65),
            ),
            const SizedBox(height: 10),
            Text(
              'Belum ada rekap di ${stats.periodLabel}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih periode lain atau atur tanggal selesai untuk tontonan lama (mis. 2025) di bawah.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCards(
    BuildContext context,
    WatchStats stats, {
    required bool fourInRow,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final cards = [
      _MetricCard(
        icon: Icons.check_circle_outline_rounded,
        iconColor: colorScheme.primary,
        label: 'Total Rekap',
        value: '${stats.totalCount}',
        subtitle: '${stats.filmCount} film • ${stats.serialCount} serial',
      ),
      _MetricCard(
        icon: Icons.star_rounded,
        iconColor: colorScheme.secondary,
        label: 'Rata Rating',
        value: stats.ratedCount == 0
            ? '—'
            : '${stats.averageRating.toStringAsFixed(1)} / 10',
        subtitle: stats.ratedCount == 0
            ? 'Belum ada nilai'
            : 'Dari ${stats.ratedCount} judul',
      ),
      _MetricCard(
        icon: Icons.schedule_rounded,
        iconColor: colorScheme.primary,
        label: 'Durasi Film',
        value: WatchStats.formatDuration(stats.totalFilmMinutes),
        subtitle: '${stats.filmCount} film',
      ),
      _MetricCard(
        icon: Icons.playlist_play_rounded,
        iconColor: colorScheme.secondary,
        label: 'Episode Serial',
        value: '${stats.totalSerialEpisodes} ep',
        subtitle: '${stats.serialCount} serial',
      ),
    ];

    if (fourInRow) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 10),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildUndatedSection(BuildContext context, WatchStats stats) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final items = stats.undatedCompletedItems;
    final displayed = _showAllUndated ? items : items.take(5).toList();

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.secondary.withValues(alpha: 0.11),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.secondary.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.event_note_outlined,
                  size: 20,
                  color: colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Belum Punya Tanggal Selesai (${items.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Judul ini sudah berstatus Selesai, tapi belum punya tanggal jadi belum masuk filter Tahun, Bulan, atau Rentang.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < displayed.length; i++) ...[
              _StatsItemRow(
                item: displayed[i],
                heroTag: displayed[i].id == null
                    ? null
                    : 'stats-undated-${displayed[i].id}',
                onTap: () => _openDetail(
                  displayed[i],
                  heroTag: displayed[i].id == null
                      ? null
                      : 'stats-undated-${displayed[i].id}',
                ),
                onEditDate: () => _editCompletedDate(displayed[i]),
              ),
              if (i < displayed.length - 1) const Divider(height: 12),
            ],
            if (items.length > 5)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      setState(() => _showAllUndated = !_showAllUndated),
                  child: Text(
                    _showAllUndated
                        ? 'Tampilkan ringkas'
                        : 'Lihat semua (${items.length})',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodItemsCard(BuildContext context, WatchStats stats) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final items = stats.itemsInPeriod;
    final displayed = _showAllPeriodItems ? items : items.take(10).toList();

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
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.list_alt_rounded,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daftar di ${stats.periodLabel} (${items.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Ketuk tanggal untuk memindahkan tontonan ke bulan/tahun lain.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < displayed.length; i++) ...[
              _StatsItemRow(
                item: displayed[i],
                heroTag: displayed[i].id == null
                    ? null
                    : 'stats-period-${displayed[i].id}',
                onTap: () => _openDetail(
                  displayed[i],
                  heroTag: displayed[i].id == null
                      ? null
                      : 'stats-period-${displayed[i].id}',
                ),
                onEditDate: () => _editCompletedDate(displayed[i]),
              ),
              if (i < displayed.length - 1) const Divider(height: 12),
            ],
            if (items.length > 10)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(
                    () => _showAllPeriodItems = !_showAllPeriodItems,
                  ),
                  child: Text(
                    _showAllPeriodItems
                        ? 'Tampilkan ringkas'
                        : 'Lihat semua (${items.length})',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CollectionStatusStrip extends StatelessWidget {
  const _CollectionStatusStrip({required this.stats});

  final WatchStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Widget pill(String label, int value) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colorScheme.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$value',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          pill('Koleksi', stats.totalCollection),
          const SizedBox(width: 6),
          pill('Selesai', stats.totalFinishedInCollection),
          const SizedBox(width: 6),
          pill('Ditonton', stats.activeWatchingCount),
          const SizedBox(width: 6),
          pill('Rencana', stats.plannedCount),
          const SizedBox(width: 6),
          pill('Ditunda', stats.onHoldCount),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surface.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: iconColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilmVsSerialCard extends StatelessWidget {
  const _FilmVsSerialCard({required this.stats});

  final WatchStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = stats.totalCount;
    final filmPct = total == 0 ? 0 : ((stats.filmCount / total) * 100).round();
    final serialPct =
        total == 0 ? 0 : ((stats.serialCount / total) * 100).round();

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
            Text(
              'Film vs Serial',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 14,
                child: total == 0
                    ? ColoredBox(color: colorScheme.surfaceContainerHighest)
                    : Row(
                        children: [
                          if (stats.filmCount > 0)
                            Expanded(
                              flex: stats.filmCount,
                              child: ColoredBox(color: colorScheme.primary),
                            ),
                          if (stats.serialCount > 0)
                            Expanded(
                              flex: stats.serialCount,
                              child: ColoredBox(color: colorScheme.secondary),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _LegendItem(
                    color: colorScheme.primary,
                    label: 'Film',
                    value: '${stats.filmCount} ($filmPct%)',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _LegendItem(
                    color: colorScheme.secondary,
                    label: 'Serial',
                    value: '${stats.serialCount} ($serialPct%)',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityBarChartCard extends StatelessWidget {
  const _ActivityBarChartCard({
    required this.stats,
    required this.onSelectMonth,
  });

  final WatchStats stats;
  final void Function(int year, int month) onSelectMonth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final buckets = stats.chartBuckets;
    final maxTotal = stats.maxBucketTotal;
    final useScroll =
        buckets.length > 12 || buckets.any((b) => b.label.length > 3);

    Widget buildBarSlot(BarBucket bucket) {
      final targetRatio = maxTotal == 0 ? 0.0 : bucket.total / maxTotal;
      final canTap =
          stats.chartCanDrillDown && bucket.year != null && bucket.month != null;

      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: canTap ? () => onSelectMonth(bucket.year!, bucket.month!) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: SizedBox(
            height: 158,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  height: 18,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        bucket.total > 0 ? '${bucket.total}' : '',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 108,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: targetRatio),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      builder: (context, ratio, _) {
                        final barHeight = ratio * 108;
                        if (bucket.total == 0 || barHeight <= 0.5) {
                          return Container(
                            width: 14,
                            height: 3,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          );
                        }
                        return ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          child: SizedBox(
                            width: useScroll ? 22 : 16,
                            height: barHeight,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (bucket.serialCount > 0)
                                  Expanded(
                                    flex: bucket.serialCount,
                                    child: ColoredBox(
                                      color: colorScheme.secondary,
                                    ),
                                  ),
                                if (bucket.filmCount > 0)
                                  Expanded(
                                    flex: bucket.filmCount,
                                    child: ColoredBox(
                                      color: colorScheme.primary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 20,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        bucket.label,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          color: colorScheme.onSurfaceVariant,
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
            Text(
              stats.chartTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            if (stats.chartCanDrillDown) ...[
              const SizedBox(height: 2),
              Text(
                'Ketuk batang bulan untuk membuka rincian bulan tersebut.',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (useScroll)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: buckets
                      .map(
                        (bucket) => SizedBox(
                          width: 48,
                          child: buildBarSlot(bucket),
                        ),
                      )
                      .toList(),
                ),
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: buckets
                    .map((bucket) => Expanded(child: buildBarSlot(bucket)))
                    .toList(),
              ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _TinyKey(color: colorScheme.primary, label: 'Film'),
                const SizedBox(width: 12),
                _TinyKey(color: colorScheme.secondary, label: 'Serial'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TinyKey extends StatelessWidget {
  const _TinyKey({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2.5),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _RankedBreakdownCard extends StatelessWidget {
  const _RankedBreakdownCard({
    required this.title,
    required this.icon,
    required this.emptyText,
    required this.items,
    required this.total,
    required this.barColor,
  });

  final String title;
  final IconData icon;
  final String emptyText;
  final List<NamedCount> items;
  final int total;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final maxCount = items.isEmpty ? 0 : items.first.count;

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
                Icon(icon, size: 18, color: barColor),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Text(
                emptyText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    _RankedRow(
                      entry: items[i],
                      ratio: maxCount == 0 ? 0.0 : items[i].count / maxCount,
                      percent: (items[i].shareOf(total) * 100).round(),
                      barColor: barColor,
                    ),
                    if (i < items.length - 1) const SizedBox(height: 10),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RankedRow extends StatelessWidget {
  const _RankedRow({
    required this.entry,
    required this.ratio,
    required this.percent,
    required this.barColor,
  });

  final NamedCount entry;
  final double ratio;
  final int percent;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                entry.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${entry.count} ($percent%)',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: ratio),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _StatsItemRow extends StatelessWidget {
  const _StatsItemRow({
    required this.item,
    this.heroTag,
    required this.onTap,
    required this.onEditDate,
  });

  final WatchItem item;
  final String? heroTag;
  final VoidCallback onTap;
  final VoidCallback onEditDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasDate = WatchStats.parseCompletedDate(item.completedAt) != null;
    final dateText = hasDate
        ? WatchStats.formatCompletedAt(item.completedAt!)
        : 'Atur tanggal';

    final metaParts = <String>[
      item.isFilm ? 'Film' : 'Serial',
      item.origin,
      if (item.rating > 0) '★ ${item.rating.toStringAsFixed(1)}',
    ];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _MiniPoster(item: item, heroTag: heroTag),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    metaParts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: onEditDate,
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: hasDate
                            ? colorScheme.primary.withValues(alpha: 0.13)
                            : colorScheme.secondary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            hasDate
                                ? Icons.event_available_outlined
                                : Icons.edit_calendar_outlined,
                            size: 13.5,
                            color: hasDate
                                ? colorScheme.primary
                                : colorScheme.secondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            dateText,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: hasDate
                                  ? colorScheme.primary
                                  : colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPoster extends StatelessWidget {
  const _MiniPoster({
    required this.item,
    this.heroTag,
  });

  final WatchItem item;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final path = item.posterPath;

    Widget fallback() => Container(
          width: 44,
          height: 62,
          color: colorScheme.surfaceContainerHighest,
          child: Icon(
            item.isFilm ? Icons.movie_outlined : Icons.tv_outlined,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
        );

    Widget visual = (path == null || path.isEmpty)
        ? fallback()
        : Image.file(
            File(path),
            width: 44,
            height: 62,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback(),
          );

    if (heroTag != null) {
      visual = Hero(
        tag: heroTag!,
        flightShuttleBuilder: (_, _, _, _, toHeroContext) {
          final target = toHeroContext.widget;
          final inner = target is Hero ? target.child : target;
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: inner,
          );
        },
        child: visual,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: visual,
    );
  }
}
