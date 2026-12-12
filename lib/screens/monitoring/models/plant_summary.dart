/// Model ringkas tanaman untuk kebutuhan Modul 4 (Read-Only).
/// Menyimpan identitas tanaman milik Anggota 1 untuk ditampilkan di dashboard.
class PlantSummary {
  final String id;
  final String name;
  final String? imagePath;
  final String? photoPath; // Field opsional foto tanaman milik Anggota 1
  final bool isActive;
  final int scanCount; // Jumlah pemeriksaan untuk ditampilkan pada dropdown
  final DateTime? plantedDate; // Tanggal tanam untuk menghitung umur HST milik Anggota 1

  const PlantSummary({
    required this.id,
    required this.name,
    this.imagePath,
    this.photoPath,
    this.isActive = true,
    this.scanCount = 0,
    this.plantedDate,
  });

  /// Mengambil path foto (mengutamakan photoPath, lalu imagePath)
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
