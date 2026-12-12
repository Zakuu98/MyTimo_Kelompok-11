import 'diagnosis_summary.dart';

/// Representasi tren perkembangan kondisi tanaman antara 2 pemeriksaan berurutan.
enum ProgressTrend {
  /// Kondisi tanaman membaik (dari terinfeksi menjadi sehat)
  improved,

  /// Kondisi tanaman memburuk (dari sehat menjadi terinfeksi)
  worsened,

  /// Kondisi tanaman tetap (penyakit sama atau sama-sama terinfeksi)
  same,
}

/// Daftar konstanta nama kelas diagnosis yang merepresentasikan kondisi sehat.
///
/// Modul 4 mengasumsikan model klasifikasi AI Anggota 2 memberikan label
/// "Sehat" atau "Healthy" untuk tanaman tanpa infeksi.
const List<String> kHealthyClassNames = [
  'sehat',
  'healthy',
  'tanaman sehat',
  'healthy plant',
  'daun sehat',
];

/// Helper murni untuk mengecek apakah suatu [diseaseName] merupakan kondisi sehat.
bool isHealthy(String diseaseName) {
  final normalized = diseaseName.trim().toLowerCase();
  return kHealthyClassNames.contains(normalized);
}

/// Fungsi murni (pure function) untuk menentukan tren perkembangan antara
/// pemeriksaan sebelumnya ([previous]) dan pemeriksaan terbaru ([latest]).
///
/// Aturan:
/// 1. `previous` terinfeksi dan `latest` sehat -> [ProgressTrend.improved]
/// 2. `previous` sehat dan `latest` terinfeksi -> [ProgressTrend.worsened]
/// 3. Selain itu (penyakit sama, atau sama-sama terinfeksi, atau sama-sama sehat) -> [ProgressTrend.same]
ProgressTrend resolveProgressTrend(
  DiagnosisSummary previous,
  DiagnosisSummary latest,
) {
  final wasHealthy = isHealthy(previous.diseaseName);
  final isNowHealthy = isHealthy(latest.diseaseName);

  if (!wasHealthy && isNowHealthy) {
    return ProgressTrend.improved;
  }

  if (wasHealthy && !isNowHealthy) {
    return ProgressTrend.worsened;
  }

  return ProgressTrend.same;
}

/// Ekstensi untuk mempermudah penyajian teks label dan judul UI berdasarkan [ProgressTrend]
extension ProgressTrendX on ProgressTrend {
  /// Label ringkas untuk badge pada kartu pemeriksaan terbaru: "(Membaik)", "(Memburuk)", "(Tetap)"
  String get badgeLabel {
    switch (this) {
      case ProgressTrend.improved:
        return '(Membaik)';
      case ProgressTrend.worsened:
        return '(Memburuk)';
      case ProgressTrend.same:
        return '(Tetap)';
    }
  }

  /// Judul kartu status perkembangan (Frame 27_Monitoring_Tanaman)
  String get statusTitle {
    switch (this) {
      case ProgressTrend.improved:
        return 'Masa Pemulihan (Kondisi Membaik)';
      case ProgressTrend.worsened:
        return 'Perlu Perhatian (Kondisi Memburuk)';
      case ProgressTrend.same:
        return 'Kondisi Tetap';
    }
  }
}
