import 'watch_item.dart';

enum StatsPeriodMode {
  semua('Semua'),
  tahun('Tahun'),
  bulan('Bulan'),
  rentang('Rentang');

  const StatsPeriodMode(this.label);
  final String label;
}

class NamedCount {
  const NamedCount({
    required this.label,
    required this.count,
  });

  final String label;
  final int count;

  double shareOf(int total) => total <= 0 ? 0.0 : count / total;
}

class BarBucket {
  const BarBucket({
    required this.label,
    required this.filmCount,
    required this.serialCount,
    this.year,
    this.month,
  });

  final String label;
  final int filmCount;
  final int serialCount;
  final int? year;
  final int? month;

  int get total => filmCount + serialCount;
}

class WatchStats {
  const WatchStats({
    required this.mode,
    required this.periodLabel,
    required this.itemsInPeriod,
    required this.undatedCompletedItems,
    required this.totalCollection,
    required this.totalFinishedInCollection,
    required this.activeWatchingCount,
    required this.plannedCount,
    required this.onHoldCount,
    required this.filmCount,
    required this.serialCount,
    required this.totalFilmMinutes,
    required this.totalSerialEpisodes,
    required this.ratedCount,
    required this.averageRating,
    required this.chartBuckets,
    required this.chartTitle,
    required this.chartCanDrillDown,
    required this.topGenres,
    required this.originCounts,
    required this.availableYears,
  });

  static const List<String> shortMonths = [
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

  static const List<String> fullMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final StatsPeriodMode mode;
  final String periodLabel;
  final List<WatchItem> itemsInPeriod;
  final List<WatchItem> undatedCompletedItems;
  final int totalCollection;
  final int totalFinishedInCollection;
  final int activeWatchingCount;
  final int plannedCount;
  final int onHoldCount;
  final int filmCount;
  final int serialCount;
  final int totalFilmMinutes;
  final int totalSerialEpisodes;
  final int ratedCount;
  final double averageRating;
  final List<BarBucket> chartBuckets;
  final String chartTitle;
  final bool chartCanDrillDown;
  final List<NamedCount> topGenres;
  final List<NamedCount> originCounts;
  final List<int> availableYears;

  int get totalCount => itemsInPeriod.length;

  int get maxBucketTotal {
    var maxVal = 0;
    for (final bucket in chartBuckets) {
      if (bucket.total > maxVal) maxVal = bucket.total;
    }
    return maxVal;
  }

  /// Parsing tanggal format yyyy-MM-dd ke DateTime tanggal lokal (jam 00:00)
  /// supaya perbandingan rentang tidak meleset gara-gara jam/zona waktu.
  static DateTime? parseCompletedDate(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static String formatDate(DateTime date) {
    return '${date.day} ${shortMonths[date.month - 1]} ${date.year}';
  }

  static String formatCompletedAt(String raw) {
    final parsed = parseCompletedDate(raw);
    if (parsed == null) return raw;
    return formatDate(parsed);
  }

  static String formatDuration(int totalMinutes) {
    if (totalMinutes <= 0) return '0 mnt';
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) return '$minutes mnt';
    if (minutes == 0) return '$hours jam';
    return '$hours jam $minutes mnt';
  }

  static WatchStats compute({
    required List<WatchItem> allItems,
    required StatsPeriodMode mode,
    required int selectedYear,
    required int selectedMonth,
    DateTime? rangeStart,
    DateTime? rangeEnd,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Hitung ringkasan status dari seluruh koleksi.
    var totalFinished = 0;
    var activeWatching = 0;
    var planned = 0;
    var onHold = 0;
    final yearSet = <int>{now.year};
    final undatedCompleted = <WatchItem>[];

    for (final item in allItems) {
      switch (item.status) {
        case 'Selesai':
          totalFinished++;
          break;
        case 'Sedang Ditonton':
          activeWatching++;
          break;
        case 'Ingin Ditonton':
          planned++;
          break;
        case 'Ditunda':
          onHold++;
          break;
      }

      final completedDate = parseCompletedDate(item.completedAt);
      if (completedDate != null) {
        yearSet.add(completedDate.year);
      } else if (item.status == 'Selesai') {
        undatedCompleted.add(item);
      }
    }

    undatedCompleted.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final availableYears = yearSet.toList()..sort((a, b) => b.compareTo(a));

    // Normalisasi rentang kustom agar start <= end.
    var effectiveStart = rangeStart == null
        ? DateTime(now.year, 1, 1)
        : DateTime(rangeStart.year, rangeStart.month, rangeStart.day);
    var effectiveEnd = rangeEnd == null
        ? today
        : DateTime(rangeEnd.year, rangeEnd.month, rangeEnd.day);
    if (effectiveStart.isAfter(effectiveEnd)) {
      final temp = effectiveStart;
      effectiveStart = effectiveEnd;
      effectiveEnd = temp;
    }

    // Filter item yang masuk rekap sesuai mode periode aktif.
    final itemsInPeriod = <WatchItem>[];
    for (final item in allItems) {
      final completedDate = parseCompletedDate(item.completedAt);
      final matches = switch (mode) {
        StatsPeriodMode.semua =>
          completedDate != null || item.status == 'Selesai',
        StatsPeriodMode.tahun =>
          completedDate != null && completedDate.year == selectedYear,
        StatsPeriodMode.bulan => completedDate != null &&
            completedDate.year == selectedYear &&
            completedDate.month == selectedMonth,
        StatsPeriodMode.rentang => completedDate != null &&
            !completedDate.isBefore(effectiveStart) &&
            !completedDate.isAfter(effectiveEnd),
      };
      if (matches) {
        itemsInPeriod.add(item);
      }
    }

    itemsInPeriod.sort((a, b) {
      final dateA = parseCompletedDate(a.completedAt);
      final dateB = parseCompletedDate(b.completedAt);
      if (dateA != null && dateB != null) {
        final byDate = dateB.compareTo(dateA);
        if (byDate != 0) return byDate;
      } else if (dateA != null) {
        return -1;
      } else if (dateB != null) {
        return 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });

    // Hitung agregat utama.
    var filmCount = 0;
    var serialCount = 0;
    var totalFilmMinutes = 0;
    var totalSerialEpisodes = 0;
    var ratingSum = 0.0;
    var ratedCount = 0;

    final genreCounts = <String, int>{};
    final genreDisplayNames = <String, String>{};
    final originCountsMap = <String, int>{};

    final filmByMonth = <int, int>{};
    final serialByMonth = <int, int>{};
    final weekFilm = List<int>.filled(5, 0);
    final weekSerial = List<int>.filled(5, 0);

    for (final item in itemsInPeriod) {
      if (item.isFilm) {
        filmCount++;
        final mins = item.durasiMenit ?? 0;
        if (mins > 0) totalFilmMinutes += mins;
      } else {
        serialCount++;
        final eps = item.epsSekarang ?? 0;
        if (eps > 0) totalSerialEpisodes += eps;
      }

      if (item.rating > 0) {
        ratingSum += item.rating;
        ratedCount++;
      }

      for (final genre in item.genreList) {
        final key = genre.toLowerCase();
        genreDisplayNames.putIfAbsent(key, () => genre);
        genreCounts[key] = (genreCounts[key] ?? 0) + 1;
      }

      final originLabel =
          item.origin.trim().isEmpty ? 'Lainnya' : item.origin.trim();
      originCountsMap[originLabel] = (originCountsMap[originLabel] ?? 0) + 1;

      final completedDate = parseCompletedDate(item.completedAt);
      if (completedDate != null) {
        final monthKey = completedDate.year * 100 + completedDate.month;
        if (item.isFilm) {
          filmByMonth[monthKey] = (filmByMonth[monthKey] ?? 0) + 1;
        } else {
          serialByMonth[monthKey] = (serialByMonth[monthKey] ?? 0) + 1;
        }

        if (mode == StatsPeriodMode.bulan) {
          final bucketIndex = ((completedDate.day - 1) ~/ 7).clamp(0, 4);
          if (item.isFilm) {
            weekFilm[bucketIndex]++;
          } else {
            weekSerial[bucketIndex]++;
          }
        }
      }
    }

    // Susun data grafik sesuai mode periode.
    final chartBuckets = <BarBucket>[];
    String chartTitle;
    bool chartCanDrillDown;

    switch (mode) {
      case StatsPeriodMode.tahun:
        chartTitle = 'Aktivitas Bulanan $selectedYear';
        chartCanDrillDown = true;
        for (var m = 1; m <= 12; m++) {
          final key = selectedYear * 100 + m;
          chartBuckets.add(
            BarBucket(
              label: shortMonths[m - 1],
              filmCount: filmByMonth[key] ?? 0,
              serialCount: serialByMonth[key] ?? 0,
              year: selectedYear,
              month: m,
            ),
          );
        }
        break;

      case StatsPeriodMode.bulan:
        chartTitle = 'Sebaran Tanggal (${fullMonths[selectedMonth - 1]})';
        chartCanDrillDown = false;
        const dayLabels = ['1–7', '8–14', '15–21', '22–28', '29+'];
        for (var i = 0; i < 5; i++) {
          chartBuckets.add(
            BarBucket(
              label: dayLabels[i],
              filmCount: weekFilm[i],
              serialCount: weekSerial[i],
            ),
          );
        }
        break;

      case StatsPeriodMode.semua:
        chartTitle = 'Riwayat per Bulan';
        chartCanDrillDown = true;
        final keys = {...filmByMonth.keys, ...serialByMonth.keys}.toList()
          ..sort();
        final distinctYears = keys.map((k) => k ~/ 100).toSet();
        final multiYear = distinctYears.length > 1;
        for (final key in keys) {
          final y = key ~/ 100;
          final m = key % 100;
          final label = multiYear
              ? '${shortMonths[m - 1]} ${(y % 100).toString().padLeft(2, '0')}'
              : shortMonths[m - 1];
          chartBuckets.add(
            BarBucket(
              label: label,
              filmCount: filmByMonth[key] ?? 0,
              serialCount: serialByMonth[key] ?? 0,
              year: y,
              month: m,
            ),
          );
        }
        break;

      case StatsPeriodMode.rentang:
        chartTitle = 'Aktivitas pada Rentang Tanggal';
        chartCanDrillDown = true;
        final monthDiff = (effectiveEnd.year - effectiveStart.year) * 12 +
            (effectiveEnd.month - effectiveStart.month);
        final multiYear = effectiveStart.year != effectiveEnd.year;

        if (monthDiff <= 24) {
          var y = effectiveStart.year;
          var m = effectiveStart.month;
          for (var i = 0; i <= monthDiff; i++) {
            final key = y * 100 + m;
            final label = multiYear
                ? '${shortMonths[m - 1]} ${(y % 100).toString().padLeft(2, '0')}'
                : shortMonths[m - 1];
            chartBuckets.add(
              BarBucket(
                label: label,
                filmCount: filmByMonth[key] ?? 0,
                serialCount: serialByMonth[key] ?? 0,
                year: y,
                month: m,
              ),
            );
            m++;
            if (m > 12) {
              m = 1;
              y++;
            }
          }
        } else {
          final keys = {...filmByMonth.keys, ...serialByMonth.keys}.toList()
            ..sort();
          for (final key in keys) {
            final y = key ~/ 100;
            final m = key % 100;
            chartBuckets.add(
              BarBucket(
                label:
                    '${shortMonths[m - 1]} ${(y % 100).toString().padLeft(2, '0')}',
                filmCount: filmByMonth[key] ?? 0,
                serialCount: serialByMonth[key] ?? 0,
                year: y,
                month: m,
              ),
            );
          }
        }
        break;
    }

    final topGenres = genreCounts.entries
        .map(
          (e) => NamedCount(
            label: genreDisplayNames[e.key] ?? e.key,
            count: e.value,
          ),
        )
        .toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        if (byCount != 0) return byCount;
        return a.label.toLowerCase().compareTo(b.label.toLowerCase());
      });

    final originCounts = originCountsMap.entries
        .map((e) => NamedCount(label: e.key, count: e.value))
        .toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        if (byCount != 0) return byCount;
        return a.label.toLowerCase().compareTo(b.label.toLowerCase());
      });

    final periodLabel = switch (mode) {
      StatsPeriodMode.semua => 'Semua Waktu',
      StatsPeriodMode.tahun => '$selectedYear',
      StatsPeriodMode.bulan =>
        '${fullMonths[selectedMonth - 1]} $selectedYear',
      StatsPeriodMode.rentang => effectiveStart == effectiveEnd
          ? formatDate(effectiveStart)
          : '${formatDate(effectiveStart)} – ${formatDate(effectiveEnd)}',
    };

    return WatchStats(
      mode: mode,
      periodLabel: periodLabel,
      itemsInPeriod: List.unmodifiable(itemsInPeriod),
      undatedCompletedItems: List.unmodifiable(undatedCompleted),
      totalCollection: allItems.length,
      totalFinishedInCollection: totalFinished,
      activeWatchingCount: activeWatching,
      plannedCount: planned,
      onHoldCount: onHold,
      filmCount: filmCount,
      serialCount: serialCount,
      totalFilmMinutes: totalFilmMinutes,
      totalSerialEpisodes: totalSerialEpisodes,
      ratedCount: ratedCount,
      averageRating: ratedCount == 0 ? 0.0 : ratingSum / ratedCount,
      chartBuckets: List.unmodifiable(chartBuckets),
      chartTitle: chartTitle,
      chartCanDrillDown: chartCanDrillDown,
      topGenres: List.unmodifiable(topGenres.take(8).toList()),
      originCounts: List.unmodifiable(originCounts),
      availableYears: List.unmodifiable(availableYears),
    );
  }
}
