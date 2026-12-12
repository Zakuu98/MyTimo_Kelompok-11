import 'diagnosis_summary.dart';
import 'progress_trend.dart';
import 'timeline_models.dart';

/// Status kelayakan perbandingan dua pemeriksaan pada Halaman 29_Perbandingan.
enum ComparisonStatus {
  /// Dua pemeriksaan valid dari tanaman yang sama dan berbeda waktu/scan.
  ready,

  /// Riwayat diagnosis valid tanaman kurang dari 2 pemeriksaan (0 atau 1).
  notEnoughData,

  /// Salah satu atau kedua scanId tidak ditemukan di riwayat tanaman ini
  /// (berasal dari tanaman lain atau ID tidak dikenal).
  notSamePlant,

  /// Salah satu pemeriksaan ditemukan namun belum memiliki diagnosis valid.
  missingDiagnosis,

  /// Kedua pilihan menunjuk pada scanId pemeriksaan yang sama.
  sameExam,
}

/// Hasil kalkulasi perbandingan antara Titik A ([older]) dan Titik B ([newer]).
class ComparisonResult {
  /// Pemeriksaan yang lebih lama (selalu Titik A).
  final TimelineEntry older;

  /// Pemeriksaan yang lebih baru (selalu Titik B).
  final TimelineEntry newer;

  /// Tren perkembangan kondisi dari [older] ke [newer].
  final ProgressTrend trend;

  /// Apakah diagnosis [older] tergolong sehat.
  final bool olderHealthy;

  /// Apakah diagnosis [newer] tergolong sehat.
  final bool newerHealthy;

  /// Ringkasan tindakan penanganan yang tercatat setelah Titik A ([older.treatmentSummary]).
  /// Bernilai `null` jika tidak ada atau kosong.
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

/// Mengecek apakah sebuah [DiagnosisSummary] memiliki data diagnosis valid.
bool _hasValidDiagnosis(DiagnosisSummary diagnosis) {
  return diagnosis.diseaseName.trim().isNotEmpty && diagnosis.confidence > 0;
}

/// Fungsi murni untuk menentukan [ComparisonStatus] dari riwayat [history]
/// dan pasangan ID pemeriksaan [olderId] serta [newerId].
///
/// Parameter opsional [pendingDiagnosisScanIds] dapat digunakan untuk menandai
/// ID pemeriksaan milik tanaman ini yang sudah dipindai tetapi belum memiliki
/// hasil diagnosis valid dari modul Anggota 2.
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

/// Fungsi murni untuk membangun [ComparisonResult] dari daftar [entries]
/// (hasil [buildTimelineEntries]) dan dua ID pemeriksaan [olderId], [newerId].
///
/// Mengurutkan otomatis berdasarkan TANGGAL sehingga yang lebih lama selalu
/// menjadi Titik A ([ComparisonResult.older]) dan yang lebih baru menjadi Titik B
/// ([ComparisonResult.newer]), tidak bergantung pada urutan argumen atau klik.
///
/// Mengembalikan `null` jika salah satu ID tidak ditemukan atau kedua ID sama.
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

  // Tentukan mana yang lebih lama berdasarkan tanggal (jika sama persis, pakai sequenceNumber).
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
