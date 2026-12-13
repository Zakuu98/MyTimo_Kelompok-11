import 'diagnosis_summary.dart';

enum ProgressTrend {
  improved,

  worsened,

  same,
}

const List<String> kHealthyClassNames = [
  'sehat',
  'healthy',
  'tanaman sehat',
  'healthy plant',
  'daun sehat',
];

bool isHealthy(String diseaseName) {
  final normalized = diseaseName.trim().toLowerCase();
  return kHealthyClassNames.contains(normalized);
}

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

extension ProgressTrendX on ProgressTrend {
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
