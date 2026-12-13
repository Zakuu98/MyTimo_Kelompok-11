import 'diagnosis_summary.dart';
import 'monitoring_record_models.dart';
import 'plant_summary.dart';

class RecordDetailData {
  final MonitoringRecord record;
  final PlantSummary plant;

  final DiagnosisSummary? diagnosis;

  const RecordDetailData({
    required this.record,
    required this.plant,
    this.diagnosis,
  });

  bool get hasLinkedExamination => diagnosis != null;
}

enum RecordDetailRow { date, disease, confidence, validation, progress }

String recordStatusLabel(RecordStatus status) => status.label;

List<RecordDetailRow> resolveDetailRows(RecordDetailData data) {
  return [
    RecordDetailRow.date,
    if (data.diagnosis != null) ...[
      RecordDetailRow.disease,
      RecordDetailRow.confidence,
      RecordDetailRow.validation,
    ],
    RecordDetailRow.progress,
  ];
}
