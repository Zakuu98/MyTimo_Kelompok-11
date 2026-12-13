import 'diagnosis_summary.dart';
import 'progress_trend.dart';
import 'timeline_models.dart';

class PlantDiagnosisEntry {
  final String plantId;
  final String plantName;
  final DiagnosisSummary diagnosis;

  const PlantDiagnosisEntry({
    required this.plantId,
    required this.plantName,
    required this.diagnosis,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlantDiagnosisEntry &&
          runtimeType == other.runtimeType &&
          plantId == other.plantId &&
          plantName == other.plantName &&
          diagnosis == other.diagnosis;

  @override
  int get hashCode => plantId.hashCode ^ plantName.hashCode ^ diagnosis.hashCode;
}

String diseaseDisplayLabel(String diseaseName) {
  if (isHealthy(diseaseName)) {
    return 'Daun Sehat';
  }

  final normalized = diseaseName.trim().toLowerCase();
  const localNames = <String, String>{
    'early blight': 'Bercak Kering (Early Blight)',
    'late blight': 'Hawar Daun (Late Blight)',
    'septoria leaf spot': 'Bercak Daun Septoria',
    'septoria': 'Bercak Daun Septoria',
    'bacterial spot': 'Bercak Bakteri (Bacterial Spot)',
    'leaf mold': 'Jamur Daun (Leaf Mold)',
    'yellow leaf curl virus': 'Virus Keriting Kuning',
    'tomato yellow leaf curl virus': 'Virus Keriting Kuning',
  };

  return localNames[normalized] ?? diseaseName;
}

class DateRange {
  final DateTime start;
  final DateTime end;

  const DateRange({
    required this.start,
    required this.end,
  });

  DateTime get startOfDay => DateTime(start.year, start.month, start.day);

  DateTime get endOfDay =>
      DateTime(end.year, end.month, end.day, 23, 59, 59, 999);

  int get dayCount {
    final diff = DateTime(end.year, end.month, end.day)
        .difference(startOfDay)
        .inDays;
    return diff < 0 ? 0 : diff + 1;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateRange &&
          runtimeType == other.runtimeType &&
          startOfDay == other.startOfDay &&
          endOfDay == other.endOfDay;

  @override
  int get hashCode => startOfDay.hashCode ^ endOfDay.hashCode;
}

DateRange defaultStatisticsRange(DateTime now) {
  final todayStart = DateTime(now.year, now.month, now.day);
  final start = DateTime(todayStart.year, todayStart.month, todayStart.day - 29);
  final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
  return DateRange(start: start, end: end);
}

enum RangePreset {
  week,
  month,
  quarter,
  thisMonth,
  all;

  String get label {
    switch (this) {
      case RangePreset.week:
        return '7 Hari';
      case RangePreset.month:
        return '30 Hari';
      case RangePreset.quarter:
        return '90 Hari';
      case RangePreset.thisMonth:
        return 'Bulan Ini';
      case RangePreset.all:
        return 'Semua';
    }
  }
}

DateTime resolveStatisticsFirstDate(
  DateTime now,
  DateTime? earliestDiagnosisDate,
) {
  final today = DateTime(now.year, now.month, now.day);
  final oneYearAgo = DateTime(today.year - 1, today.month, today.day);

  if (earliestDiagnosisDate == null) {
    return oneYearAgo;
  }

  final earliestDay = DateTime(
    earliestDiagnosisDate.year,
    earliestDiagnosisDate.month,
    earliestDiagnosisDate.day,
  );
  final resolved = earliestDay.isAfter(oneYearAgo) ? earliestDay : oneYearAgo;
  return resolved.isAfter(today) ? today : resolved;
}

DateRange rangeForPreset(
  RangePreset preset,
  DateTime now,
  DateTime? earliestDiagnosisDate,
) {
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

  switch (preset) {
    case RangePreset.week:
      return DateRange(
        start: DateTime(todayStart.year, todayStart.month, todayStart.day - 6),
        end: todayEnd,
      );

    case RangePreset.month:
      return defaultStatisticsRange(now);

    case RangePreset.quarter:
      return DateRange(
        start: DateTime(todayStart.year, todayStart.month, todayStart.day - 89),
        end: todayEnd,
      );

    case RangePreset.thisMonth:
      return DateRange(
        start: DateTime(todayStart.year, todayStart.month, 1),
        end: todayEnd,
      );

    case RangePreset.all:
      final DateTime startDay;
      if (earliestDiagnosisDate != null) {
        final earliest = DateTime(
          earliestDiagnosisDate.year,
          earliestDiagnosisDate.month,
          earliestDiagnosisDate.day,
        );
        startDay = earliest.isAfter(todayStart) ? todayStart : earliest;
      } else {
        startDay = DateTime(todayStart.year - 1, todayStart.month, todayStart.day);
      }
      return DateRange(start: startDay, end: todayEnd);
  }
}

RangePreset? detectPreset(
  DateRange range,
  DateTime now,
  DateTime? earliestDiagnosisDate,
) {
  for (final preset in RangePreset.values) {
    if (range == rangeForPreset(preset, now, earliestDiagnosisDate)) {
      return preset;
    }
  }
  return null;
}

List<DateTime?> buildMonthGrid(int year, int month) {
  final firstDay = DateTime(year, month, 1);
  final leadingEmpty = firstDay.weekday - DateTime.monday;
  final daysInMonth = DateTime(year, month + 1, 0).day;

  final cells = <DateTime?>[
    for (int i = 0; i < leadingEmpty; i++) null,
    for (int day = 1; day <= daysInMonth; day++) DateTime(year, month, day),
  ];

  final remainder = cells.length % 7;
  if (remainder != 0) {
    final trailingEmpty = 7 - remainder;
    for (int i = 0; i < trailingEmpty; i++) {
      cells.add(null);
    }
  }

  return List.unmodifiable(cells);
}

class RangeSelection {
  final DateTime? start;
  final DateTime? end;

  const RangeSelection({
    this.start,
    this.end,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RangeSelection &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end;

  @override
  int get hashCode => start.hashCode ^ end.hashCode;
}

RangeSelection applyDayTap(RangeSelection selection, DateTime day) {
  final normalizedDay = DateTime(day.year, day.month, day.day);

  if (selection.start == null || selection.end != null) {
    return RangeSelection(start: normalizedDay, end: null);
  }

  final currentStart = DateTime(
    selection.start!.year,
    selection.start!.month,
    selection.start!.day,
  );

  if (normalizedDay.isBefore(currentStart)) {
    return RangeSelection(start: normalizedDay, end: null);
  }

  return RangeSelection(start: currentStart, end: normalizedDay);
}

Set<DateTime> daysWithData(List<PlantDiagnosisEntry> entries) {
  return {
    for (final entry in entries)
      DateTime(
        entry.diagnosis.date.year,
        entry.diagnosis.date.month,
        entry.diagnosis.date.day,
      ),
  };
}

List<PlantDiagnosisEntry> filterEntriesByRange(
  List<PlantDiagnosisEntry> entries,
  DateRange range,
) {
  final startBound = range.startOfDay;
  final endBound = range.endOfDay;

  return entries.where((entry) {
    final d = entry.diagnosis.date;
    return !d.isBefore(startBound) && !d.isAfter(endBound);
  }).toList();
}

class DiseaseShare {
  final String label;
  final int count;
  final int percent;
  final bool isHealthy;
  final List<PlantDiagnosisEntry> entries;

  const DiseaseShare({
    required this.label,
    required this.count,
    required this.percent,
    required this.isHealthy,
    this.entries = const [],
  });
}

class TrendBucket {
  final DateTime start;
  final DateTime end;
  final int total;
  final int healthy;
  final int infected;
  final int improved;
  final int worsened;
  final int same;
  final List<PlantDiagnosisEntry> entries;

  const TrendBucket({
    required this.start,
    required this.end,
    required this.total,
    required this.healthy,
    required this.infected,
    required this.improved,
    required this.worsened,
    required this.same,
    required this.entries,
  });

  double? get healthyRatio => total == 0 ? null : healthy / total;

  int? get healthyPercent =>
      total == 0 ? null : ((healthy * 100) / total).round();
}

TrendBucket? lastDataBucket(List<TrendBucket> buckets) {
  for (int i = buckets.length - 1; i >= 0; i--) {
    if (buckets[i].total > 0) {
      return buckets[i];
    }
  }
  return null;
}

int? healthyPercentChange(List<TrendBucket> buckets) {
  final dataBuckets = buckets.where((b) => b.total > 0).toList();
  if (dataBuckets.length < 2) return null;

  final prevPercent = dataBuckets[dataBuckets.length - 2].healthyPercent!;
  final lastPercent = dataBuckets.last.healthyPercent!;
  return lastPercent - prevPercent;
}

List<List<int>> buildLineSegments(List<TrendBucket> buckets) {
  final segments = <List<int>>[];
  var current = <int>[];

  for (int i = 0; i < buckets.length; i++) {
    if (buckets[i].total > 0) {
      current.add(i);
    } else if (current.isNotEmpty) {
      segments.add(current);
      current = <int>[];
    }
  }

  if (current.isNotEmpty) {
    segments.add(current);
  }

  return segments;
}

String trendCaption(List<TrendBucket> buckets) {
  final last = lastDataBucket(buckets);
  if (last == null) {
    return 'Belum ada data pada rentang ini.';
  }

  final percent = last.healthyPercent!;
  final summary =
      'Minggu terakhir: $percent% sehat (${last.healthy} dari ${last.total} pemeriksaan).';

  final diff = healthyPercentChange(buckets);
  final String changeSentence;
  if (diff == null) {
    changeSentence = '';
  } else if (diff > 0) {
    changeSentence = ' Naik $diff poin dibanding sebelumnya.';
  } else if (diff < 0) {
    changeSentence = ' Turun ${diff.abs()} poin dibanding sebelumnya.';
  } else {
    changeSentence = ' Sama seperti sebelumnya.';
  }

  return '$summary$changeSentence Dihitung dari diagnosis yang tersimpan.';
}

class DiagnosisStatistics {
  final int total;
  final int healthyCount;
  final int infectedCount;
  final int healthyPercent;
  final int infectedPercent;
  final List<DiseaseShare> distribution;
  final List<TrendBucket> buckets;

  const DiagnosisStatistics({
    required this.total,
    required this.healthyCount,
    required this.infectedCount,
    required this.healthyPercent,
    required this.infectedPercent,
    required this.distribution,
    required this.buckets,
  });
}

DiagnosisStatistics buildDiagnosisStatistics(
  List<PlantDiagnosisEntry> allEntries,
  DateRange range,
) {
  final Map<String, List<PlantDiagnosisEntry>> byPlant = {};
  for (final entry in allEntries) {
    byPlant.putIfAbsent(entry.plantId, () => []).add(entry);
  }

  final Map<String, ProgressTrend?> trendByPlantAndScan = {};
  for (final mapEntry in byPlant.entries) {
    final plantId = mapEntry.key;
    final sortedNewestFirst = List<PlantDiagnosisEntry>.from(mapEntry.value)
      ..sort((a, b) => b.diagnosis.date.compareTo(a.diagnosis.date));

    final timeline = buildTimelineEntries(
      sortedNewestFirst.map((e) => e.diagnosis).toList(),
    );

    for (final item in timeline) {
      final compositeKey = '$plantId::${item.diagnosis.scanId}';
      trendByPlantAndScan[compositeKey] = item.trend;
    }
  }

  final filtered = filterEntriesByRange(allEntries, range)
    ..sort((a, b) => b.diagnosis.date.compareTo(a.diagnosis.date));

  final total = filtered.length;
  int healthyCount = 0;
  for (final entry in filtered) {
    if (isHealthy(entry.diagnosis.diseaseName)) {
      healthyCount++;
    }
  }
  final infectedCount = total - healthyCount;

  final int healthyPercent =
      total == 0 ? 0 : ((healthyCount * 100) / total).round();
  final int infectedPercent = total == 0 ? 0 : (100 - healthyPercent);

  final List<DiseaseShare> distribution = [];
  if (total > 0) {
    final Map<String, _DiseaseAccumulator> grouped = {};
    for (final entry in filtered) {
      final healthyFlag = isHealthy(entry.diagnosis.diseaseName);
      final label = diseaseDisplayLabel(entry.diagnosis.diseaseName);
      final acc = grouped.putIfAbsent(
        label,
        () => _DiseaseAccumulator(label: label, isHealthy: healthyFlag),
      );
      acc.entries.add(entry);
    }

    for (final acc in grouped.values) {
      final count = acc.entries.length;
      final percent = ((count * 100) / total).round();
      distribution.add(
        DiseaseShare(
          label: acc.label,
          count: count,
          percent: percent,
          isHealthy: acc.isHealthy,
          entries: List.unmodifiable(acc.entries),
        ),
      );
    }

    distribution.sort((a, b) {
      final countCmp = b.count.compareTo(a.count);
      if (countCmp != 0) return countCmp;
      return a.label.compareTo(b.label);
    });
  }

  final List<TrendBucket> buckets = [];
  final rangeStart = range.startOfDay;
  final rangeEndDay = DateTime(range.end.year, range.end.month, range.end.day);
  final totalDays = range.dayCount;

  if (totalDays > 0 && !rangeEndDay.isBefore(rangeStart)) {
    final stepDays = totalDays <= 14 ? 1 : 7;
    var cursor = rangeStart;

    while (!cursor.isAfter(rangeEndDay)) {
      final bucketStart = cursor;
      final rawEndDay = DateTime(cursor.year, cursor.month, cursor.day + stepDays - 1);
      final bucketEndDay = rawEndDay.isAfter(rangeEndDay) ? rangeEndDay : rawEndDay;
      final bucketEnd = DateTime(
        bucketEndDay.year,
        bucketEndDay.month,
        bucketEndDay.day,
        23,
        59,
        59,
        999,
      );

      final bucketEntries = filtered.where((entry) {
        final d = entry.diagnosis.date;
        return !d.isBefore(bucketStart) && !d.isAfter(bucketEnd);
      }).toList();

      int bHealthy = 0;
      int bImproved = 0;
      int bWorsened = 0;
      int bSame = 0;

      for (final entry in bucketEntries) {
        if (isHealthy(entry.diagnosis.diseaseName)) {
          bHealthy++;
        }
        final trend =
            trendByPlantAndScan['${entry.plantId}::${entry.diagnosis.scanId}'];
        switch (trend) {
          case ProgressTrend.improved:
            bImproved++;
            break;
          case ProgressTrend.worsened:
            bWorsened++;
            break;
          case ProgressTrend.same:
            bSame++;
            break;
          case null:
            break;
        }
      }

      final bTotal = bucketEntries.length;
      buckets.add(
        TrendBucket(
          start: bucketStart,
          end: bucketEnd,
          total: bTotal,
          healthy: bHealthy,
          infected: bTotal - bHealthy,
          improved: bImproved,
          worsened: bWorsened,
          same: bSame,
          entries: List.unmodifiable(bucketEntries),
        ),
      );

      cursor = DateTime(bucketEndDay.year, bucketEndDay.month, bucketEndDay.day + 1);
    }
  }

  return DiagnosisStatistics(
    total: total,
    healthyCount: healthyCount,
    infectedCount: infectedCount,
    healthyPercent: healthyPercent,
    infectedPercent: infectedPercent,
    distribution: List.unmodifiable(distribution),
    buckets: List.unmodifiable(buckets),
  );
}

class _DiseaseAccumulator {
  final String label;
  final bool isHealthy;
  final List<PlantDiagnosisEntry> entries = [];

  _DiseaseAccumulator({
    required this.label,
    required this.isHealthy,
  });
}
