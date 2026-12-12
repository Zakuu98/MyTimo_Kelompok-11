import 'diagnosis_summary.dart';
import 'monitoring_record_models.dart';
import 'plant_summary.dart';

/// Data gabungan untuk Halaman 31e_Detail_Record.
class RecordDetailData {
  final MonitoringRecord record;
  final PlantSummary plant;

  /// Diagnosis terkait pemeriksaan (read-only), `null` bila record tidak terkait
  /// pemeriksaan atau `linkedScanId` tidak ditemukan.
  final DiagnosisSummary? diagnosis;

  const RecordDetailData({
    required this.record,
    required this.plant,
    this.diagnosis,
  });

  /// `true` bila record terhubung ke pemeriksaan yang diagnosisnya ditemukan.
  bool get hasLinkedExamination => diagnosis != null;
}

/// Baris pada kartu detail record.
enum RecordDetailRow { date, disease, confidence, validation, progress }

/// Label status record. Memakai label yang sudah ada di [RecordStatus].
String recordStatusLabel(RecordStatus status) => status.label;

/// Fungsi murni penentu baris yang tampil.
///
/// Baris Penyakit, Confidence, dan Status validasi hanya tampil bila ada diagnosis.
/// Asumsi: "Status validasi" selalu "Valid" karena riwayat hanya berisi diagnosis valid.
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
