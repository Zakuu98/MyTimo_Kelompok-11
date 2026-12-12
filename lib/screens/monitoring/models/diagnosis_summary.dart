/// Ringkasan diagnosis pemeriksaan tanaman (Read-Only di Modul 4).
///
/// Data ini dicatat dan dikelola oleh:
/// - Anggota 1: Riwayat Pemindaian (Scan History) & Foto Daun
/// - Anggota 2: Hasil Klasifikasi Model AI & Nilai Kepercayaan (Confidence)
class DiagnosisSummary {
  /// ID riwayat pemindaian yang tersimpan
  final String scanId;

  /// Nama penyakit tanaman tomat hasil diagnosis (misal: "Early Blight", "Late Blight", "Sehat")
  final String diseaseName;

  /// Nilai kepercayaan model AI (rentang 0.0 sampai 1.0)
  final double confidence;

  /// Tanggal dilakukannya pemindaian / diagnosis
  final DateTime date;

  /// Path lokal foto daun saat diperiksa (nullable, jika null tampilkan placeholder)
  final String? photoPath;

  /// Catatan pemindaian tanaman milik Anggota 1 (opsional)
  final String? note;

  const DiagnosisSummary({
    required this.scanId,
    required this.diseaseName,
    required this.confidence,
    required this.date,
    this.photoPath,
    this.note,
  });

  /// Mengonversi nilai confidence desimal menjadi persentase bilangan bulat (misal 94%)
  int get confidencePercentage => (confidence * 100).round();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiagnosisSummary &&
          runtimeType == other.runtimeType &&
          scanId == other.scanId &&
          diseaseName == other.diseaseName &&
          confidence == other.confidence &&
          date == other.date &&
          photoPath == other.photoPath &&
          note == other.note;

  @override
  int get hashCode =>
      scanId.hashCode ^
      diseaseName.hashCode ^
      confidence.hashCode ^
      date.hashCode ^
      photoPath.hashCode ^
      note.hashCode;
}
