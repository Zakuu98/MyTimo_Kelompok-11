class PlantSummary {
  final String id;
  final String name;
  final String? imagePath;
  final String? photoPath;
  final bool isActive;
  final int scanCount;
  final DateTime? plantedDate;

  const PlantSummary({
    required this.id,
    required this.name,
    this.imagePath,
    this.photoPath,
    this.isActive = true,
    this.scanCount = 0,
    this.plantedDate,
  });

  String? get effectivePhotoPath => photoPath ?? imagePath;

  PlantSummary copyWith({
    String? id,
    String? name,
    String? imagePath,
    String? photoPath,
    bool? isActive,
    int? scanCount,
    DateTime? plantedDate,
  }) {
    return PlantSummary(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      photoPath: photoPath ?? this.photoPath,
      isActive: isActive ?? this.isActive,
      scanCount: scanCount ?? this.scanCount,
      plantedDate: plantedDate ?? this.plantedDate,
    );
  }

  @override
  String toString() =>
      'PlantSummary(id: $id, name: $name, scanCount: $scanCount, isActive: $isActive, plantedDate: $plantedDate)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlantSummary &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          imagePath == other.imagePath &&
          photoPath == other.photoPath &&
          isActive == other.isActive &&
          scanCount == other.scanCount &&
          plantedDate == other.plantedDate;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      imagePath.hashCode ^
      photoPath.hashCode ^
      isActive.hashCode ^
      scanCount.hashCode ^
      plantedDate.hashCode;
}
