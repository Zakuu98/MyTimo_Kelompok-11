import 'diagnosis_summary.dart';
import 'progress_trend.dart';
import 'statistics_models.dart';

enum RecordStatus {
  improved,
  worsened,
  same;

  String get label {
    switch (this) {
      case RecordStatus.improved:
        return 'Membaik';
      case RecordStatus.worsened:
        return 'Memburuk';
      case RecordStatus.same:
        return 'Tetap';
    }
  }
}

class MonitoringRecord {
  final String id;
  final String plantId;
  final DateTime date;
  final String note;
  final RecordStatus status;
  final String? linkedScanId;

  final String? conditionLabel;
  final DateTime? nextCheckAt;
  final DateTime createdAt;

  const MonitoringRecord({
    required this.id,
    required this.plantId,
    required this.date,
    required this.note,
    required this.status,
    this.linkedScanId,
    this.conditionLabel,
    this.nextCheckAt,
    required this.createdAt,
  });

  MonitoringRecord copyWith({
    String? id,
    String? plantId,
    DateTime? date,
    String? note,
    RecordStatus? status,
    String? linkedScanId,
    String? conditionLabel,
    DateTime? nextCheckAt,
    DateTime? createdAt,
  }) {
    return MonitoringRecord(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      date: date ?? this.date,
      note: note ?? this.note,
      status: status ?? this.status,
      linkedScanId: linkedScanId ?? this.linkedScanId,
      conditionLabel: conditionLabel ?? this.conditionLabel,
      nextCheckAt: nextCheckAt ?? this.nextCheckAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonitoringRecord &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          plantId == other.plantId &&
          date == other.date &&
          note == other.note &&
          status == other.status &&
          linkedScanId == other.linkedScanId &&
          conditionLabel == other.conditionLabel &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^
      plantId.hashCode ^
      date.hashCode ^
      note.hashCode ^
      status.hashCode ^
      linkedScanId.hashCode ^
      conditionLabel.hashCode ^
      createdAt.hashCode;
}

class ProgressSummary {
  final int totalExaminations;
  final String? initialCondition;
  final String? latestCondition;
  final List<String> detectedDiseases;
  final ProgressTrend? overallTrend;

  const ProgressSummary({
    required this.totalExaminations,
    required this.initialCondition,
    required this.latestCondition,
    required this.detectedDiseases,
    required this.overallTrend,
  });
}

String _conditionLabelForSummary(DiagnosisSummary diagnosis) {
  if (isHealthy(diagnosis.diseaseName)) {
    return 'Sehat';
  }
  return diseaseDisplayLabel(diagnosis.diseaseName);
}

ProgressSummary buildProgressSummary(List<DiagnosisSummary> history) {
  if (history.isEmpty) {
    return const ProgressSummary(
      totalExaminations: 0,
      initialCondition: null,
      latestCondition: null,
      detectedDiseases: [],
      overallTrend: null,
    );
  }

  final chronological = List<DiagnosisSummary>.from(history)
    ..sort((a, b) => a.date.compareTo(b.date));

  final total = chronological.length;
  final initialCondition = _conditionLabelForSummary(chronological.first);
  final latestCondition = _conditionLabelForSummary(chronological.last);

  final seenDiseases = <String>{};
  final detectedDiseases = <String>[];
  for (final diag in chronological) {
    if (!isHealthy(diag.diseaseName)) {
      final label = diseaseDisplayLabel(diag.diseaseName);
      if (seenDiseases.add(label)) {
        detectedDiseases.add(label);
      }
    }
  }

  final ProgressTrend? overallTrend = total >= 2
      ? resolveProgressTrend(chronological[total - 2], chronological.last)
      : null;

  return ProgressSummary(
    totalExaminations: total,
    initialCondition: initialCondition,
    latestCondition: latestCondition,
    detectedDiseases: List.unmodifiable(detectedDiseases),
    overallTrend: overallTrend,
  );
}

List<MonitoringRecord> sortRecordsNewestFirst(List<MonitoringRecord> records) {
  final sorted = List<MonitoringRecord>.from(records);
  sorted.sort((a, b) {
    final dateCmp = b.date.compareTo(a.date);
    if (dateCmp != 0) return dateCmp;
    final createdCmp = b.createdAt.compareTo(a.createdAt);
    if (createdCmp != 0) return createdCmp;
    return b.id.compareTo(a.id);
  });
  return sorted;
}

RecordStatus recordStatusFromTrend(ProgressTrend trend) {
  switch (trend) {
    case ProgressTrend.improved:
      return RecordStatus.improved;
    case ProgressTrend.worsened:
      return RecordStatus.worsened;
    case ProgressTrend.same:
      return RecordStatus.same;
  }
}

String conditionLabelForDiagnosis(DiagnosisSummary diagnosis) {
  if (isHealthy(diagnosis.diseaseName)) {
    return 'Sehat';
  }
  return diagnosis.diseaseName;
}

RecordStatus? suggestStatus(
  DiagnosisSummary? previous,
  DiagnosisSummary selected,
) {
  if (previous == null) return null;
  return recordStatusFromTrend(resolveProgressTrend(previous, selected));
}

String? validateRecordForm({
  required DateTime? date,
  required DateTime now,
  required RecordStatus? status,
}) {
  if (date == null) {
    return 'Tanggal pemeriksaan wajib diisi.';
  }
  final dateOnly = DateTime(date.year, date.month, date.day);
  final todayOnly = DateTime(now.year, now.month, now.day);
  if (dateOnly.isAfter(todayOnly)) {
    return 'Tanggal pemeriksaan tidak boleh melewati hari ini.';
  }
  if (status == null) {
    return 'Status perkembangan wajib dipilih.';
  }
  return null;
}
