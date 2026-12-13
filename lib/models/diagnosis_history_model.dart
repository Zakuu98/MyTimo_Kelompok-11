/// Model entitas Riwayat Diagnosa sesuai PRD Bab 2.5 & Desain Figma
class DiagnosisHistoryModel {
  final String id;
  final String title;
  final double confidence;
  final String timeLabel;
  final String locationTag;
  final bool isHealthy;
  final String statusText;
  final String notes;
  final String? scanId;
  final String? plantId;
  final String validationStatus;

  const DiagnosisHistoryModel({
    required this.id,
    required this.title,
    required this.confidence,
    required this.timeLabel,
    required this.locationTag,
    required this.isHealthy,
    required this.statusText,
    this.notes = '',
    this.scanId,
    this.plantId,
    this.validationStatus = 'valid',
  });

  String get formattedSubtitle => '$timeLabel $locationTag';
  String get formattedBadge => '${confidence.toStringAsFixed(1)}% $statusText';

  DiagnosisHistoryModel copyWith({
    String? id,
    String? title,
    double? confidence,
    String? timeLabel,
    String? locationTag,
    bool? isHealthy,
    String? statusText,
    String? notes,
    String? scanId,
    String? plantId,
    String? validationStatus,
  }) {
    return DiagnosisHistoryModel(
      id: id ?? this.id,
      title: title ?? this.title,
      confidence: confidence ?? this.confidence,
      timeLabel: timeLabel ?? this.timeLabel,
      locationTag: locationTag ?? this.locationTag,
      isHealthy: isHealthy ?? this.isHealthy,
      statusText: statusText ?? this.statusText,
      notes: notes ?? this.notes,
      scanId: scanId ?? this.scanId,
      plantId: plantId ?? this.plantId,
      validationStatus: validationStatus ?? this.validationStatus,
    );
  }

  factory DiagnosisHistoryModel.fromJson(Map<String, dynamic> json) {
    return DiagnosisHistoryModel(
      id: json['id'] as String,
      title: json['title'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      timeLabel: json['timeLabel'] as String,
      locationTag: json['locationTag'] as String,
      isHealthy: json['isHealthy'] as bool,
      statusText: json['statusText'] as String,
      notes: (json['notes'] as String?) ?? '',
      scanId: json['scanId'] as String?,
      plantId: json['plantId'] as String?,
      validationStatus: (json['validationStatus'] as String?) ?? 'valid',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'confidence': confidence,
      'timeLabel': timeLabel,
      'locationTag': locationTag,
      'isHealthy': isHealthy,
      'statusText': statusText,
      'notes': notes,
      if (scanId != null) 'scanId': scanId,
      if (plantId != null) 'plantId': plantId,
      'validationStatus': validationStatus,
    };
  }
}
