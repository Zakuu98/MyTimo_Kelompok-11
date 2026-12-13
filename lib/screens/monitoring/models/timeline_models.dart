import 'diagnosis_summary.dart';
import 'progress_trend.dart';

enum TimelinePeriod {
  week,
  month,
  quarter,
  all;

  int? get days {
    switch (this) {
      case TimelinePeriod.week:
        return 7;
      case TimelinePeriod.month:
        return 30;
      case TimelinePeriod.quarter:
        return 90;
      case TimelinePeriod.all:
        return null;
    }
  }

  String get label {
    switch (this) {
      case TimelinePeriod.week:
        return '7 Hari';
      case TimelinePeriod.month:
        return '30 Hari';
      case TimelinePeriod.quarter:
        return '90 Hari';
      case TimelinePeriod.all:
        return 'Semua';
    }
  }
}

class TimelineEntry {
  final DiagnosisSummary diagnosis;
  final int sequenceNumber;
  final ProgressTrend? trend;
  final bool isFirst;
  final String? note;
  final String? treatmentSummary;

  final DiagnosisSummary? previousDiagnosis;

  final int? previousSequenceNumber;

  const TimelineEntry({
    required this.diagnosis,
    required this.sequenceNumber,
    this.trend,
    this.isFirst = false,
    this.note,
    this.treatmentSummary,
    this.previousDiagnosis,
    this.previousSequenceNumber,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineEntry &&
          runtimeType == other.runtimeType &&
          diagnosis == other.diagnosis &&
          sequenceNumber == other.sequenceNumber &&
          trend == other.trend &&
          isFirst == other.isFirst &&
          note == other.note &&
          treatmentSummary == other.treatmentSummary &&
          previousDiagnosis == other.previousDiagnosis &&
          previousSequenceNumber == other.previousSequenceNumber;

  @override
  int get hashCode =>
      diagnosis.hashCode ^
      sequenceNumber.hashCode ^
      trend.hashCode ^
      isFirst.hashCode ^
      note.hashCode ^
      treatmentSummary.hashCode ^
      previousDiagnosis.hashCode ^
      previousSequenceNumber.hashCode;
}

int? calculateAgeInHst(DateTime? plantedDate, {DateTime? now}) {
  if (plantedDate == null) return null;
  final reference = now ?? DateTime.now();
  final days = reference.difference(plantedDate).inDays;
  return days < 0 ? 0 : days;
}

List<TimelineEntry> buildTimelineEntries(
  List<DiagnosisSummary> newestFirst, {
  Map<String, String?>? scanTreatments,
}) {
  if (newestFirst.isEmpty) return const [];

  final total = newestFirst.length;
  final entries = <TimelineEntry>[];

  for (int i = 0; i < total; i++) {
    final current = newestFirst[i];
    final sequenceNumber = total - i;
    final isFirst = (i == total - 1);

    ProgressTrend? trend;
    DiagnosisSummary? previousDiagnosis;
    int? previousSequenceNumber;

    if (!isFirst) {
      final previous = newestFirst[i + 1];
      trend = resolveProgressTrend(previous, current);
      previousDiagnosis = previous;
      previousSequenceNumber = total - (i + 1);
    }

    final treatment = scanTreatments?[current.scanId];

    entries.add(
      TimelineEntry(
        diagnosis: current,
        sequenceNumber: sequenceNumber,
        trend: trend,
        isFirst: isFirst,
        note: current.note,
        treatmentSummary: treatment,
        previousDiagnosis: previousDiagnosis,
        previousSequenceNumber: previousSequenceNumber,
      ),
    );
  }

  return entries;
}

List<TimelineEntry> filterEntriesByPeriod(
  List<TimelineEntry> entries,
  TimelinePeriod period, {
  DateTime? now,
}) {
  final days = period.days;
  if (days == null || period == TimelinePeriod.all) {
    return List.unmodifiable(entries);
  }

  final referenceTime = now ?? DateTime.now();
  final cutoffDate = referenceTime.subtract(Duration(days: days));

  return entries.where((entry) {
    return entry.diagnosis.date.isAfter(cutoffDate) ||
        entry.diagnosis.date.isAtSameMomentAs(cutoffDate);
  }).toList();
}
