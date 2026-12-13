class DiagnosisSummary {
  final String scanId;

  final String diseaseName;

  final double confidence;

  final DateTime date;

  final String? photoPath;

  final String? note;

  const DiagnosisSummary({
    required this.scanId,
    required this.diseaseName,
    required this.confidence,
    required this.date,
    this.photoPath,
    this.note,
  });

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
