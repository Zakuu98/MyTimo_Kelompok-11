import 'diagnosis_summary.dart';
import 'progress_trend.dart';
import 'timeline_models.dart';

enum ComparisonStatus {
  ready,

  notEnoughData,

  notSamePlant,

  missingDiagnosis,

  sameExam,
}

class ComparisonResult {
  final TimelineEntry older;

  final TimelineEntry newer;

  final ProgressTrend trend;

  final bool olderHealthy;

  final bool newerHealthy;

  final String? treatmentAfterOlder;

  const ComparisonResult({
    required this.older,
    required this.newer,
    required this.trend,
    required this.olderHealthy,
    required this.newerHealthy,
    this.treatmentAfterOlder,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComparisonResult &&
          runtimeType == other.runtimeType &&
          older == other.older &&
          newer == other.newer &&
          trend == other.trend &&
          olderHealthy == other.olderHealthy &&
          newerHealthy == other.newerHealthy &&
          treatmentAfterOlder == other.treatmentAfterOlder;

  @override
  int get hashCode =>
      older.hashCode ^
      newer.hashCode ^
      trend.hashCode ^
      olderHealthy.hashCode ^
      newerHealthy.hashCode ^
      treatmentAfterOlder.hashCode;
}

bool _hasValidDiagnosis(DiagnosisSummary diagnosis) {
  return diagnosis.diseaseName.trim().isNotEmpty && diagnosis.confidence > 0;
}

ComparisonStatus resolveComparisonStatus(
  List<DiagnosisSummary> history,
  String? olderId,
  String? newerId, {
  Set<String> pendingDiagnosisScanIds = const {},
}) {
  final isOlderPending =
      olderId != null && pendingDiagnosisScanIds.contains(olderId);
  final isNewerPending =
      newerId != null && pendingDiagnosisScanIds.contains(newerId);

  if (isOlderPending || isNewerPending) {
    return ComparisonStatus.missingDiagnosis;
  }

  if (history.length < 2) {
    return ComparisonStatus.notEnoughData;
  }

  final byId = <String, DiagnosisSummary>{
    for (final diag in history) diag.scanId: diag,
  };

  if (olderId == null ||
      newerId == null ||
      !byId.containsKey(olderId) ||
      !byId.containsKey(newerId)) {
    return ComparisonStatus.notSamePlant;
  }

  final olderDiag = byId[olderId]!;
  final newerDiag = byId[newerId]!;
  if (!_hasValidDiagnosis(olderDiag) || !_hasValidDiagnosis(newerDiag)) {
    return ComparisonStatus.missingDiagnosis;
  }

  if (olderId == newerId) {
    return ComparisonStatus.sameExam;
  }

  return ComparisonStatus.ready;
}

ComparisonResult? buildComparison(
  List<TimelineEntry> entries,
  String olderId,
  String newerId,
) {
  if (olderId == newerId) return null;

  TimelineEntry? first;
  TimelineEntry? second;

  for (final entry in entries) {
    if (entry.diagnosis.scanId == olderId) first = entry;
    if (entry.diagnosis.scanId == newerId) second = entry;
  }

  if (first == null || second == null) return null;

  final bool firstIsOlder;
  if (first.diagnosis.date.isAtSameMomentAs(second.diagnosis.date)) {
    firstIsOlder = first.sequenceNumber <= second.sequenceNumber;
  } else {
    firstIsOlder = first.diagnosis.date.isBefore(second.diagnosis.date);
  }

  final older = firstIsOlder ? first : second;
  final newer = firstIsOlder ? second : first;

  final trend = resolveProgressTrend(older.diagnosis, newer.diagnosis);
  final olderHealthy = isHealthy(older.diagnosis.diseaseName);
  final newerHealthy = isHealthy(newer.diagnosis.diseaseName);

  final rawTreatment = older.treatmentSummary?.trim();
  final treatmentAfterOlder =
      (rawTreatment != null && rawTreatment.isNotEmpty) ? rawTreatment : null;

  return ComparisonResult(
    older: older,
    newer: newer,
    trend: trend,
    olderHealthy: olderHealthy,
    newerHealthy: newerHealthy,
    treatmentAfterOlder: treatmentAfterOlder,
  );
}
