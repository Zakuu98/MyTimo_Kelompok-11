// Model untuk modul Treatment & Prevention Management
// Anggota 3: Athaya Nasywa Mahira - 2411523028

// ===========================================================================
// Enums
// ===========================================================================

enum TreatmentStatus {
  belumDimulai,
  sedangBerjalan,
  selesai,
  dibatalkan,
}

extension TreatmentStatusExt on TreatmentStatus {
  String get label {
    switch (this) {
      case TreatmentStatus.belumDimulai:
        return 'Belum Dimulai';
      case TreatmentStatus.sedangBerjalan:
        return 'Berjalan';
      case TreatmentStatus.selesai:
        return 'Selesai';
      case TreatmentStatus.dibatalkan:
        return 'Dibatalkan';
    }
  }
}

enum TreatmentPriority { rendah, sedang, tinggi, mendesak }

extension TreatmentPriorityExt on TreatmentPriority {
  String get label {
    switch (this) {
      case TreatmentPriority.rendah:
        return 'Rendah';
      case TreatmentPriority.sedang:
        return 'Sedang';
      case TreatmentPriority.tinggi:
        return 'Tinggi';
      case TreatmentPriority.mendesak:
        return 'Mendesak';
    }
  }
}

// ===========================================================================
// TreatmentStep
// ===========================================================================

class TreatmentStep {
  final String id;
  final String description;
  final bool isCompleted;
  final DateTime? completedAt;

  const TreatmentStep({
    required this.id,
    required this.description,
    this.isCompleted = false,
    this.completedAt,
  });

  TreatmentStep copyWith({
    String? id,
    String? description,
    bool? isCompleted,
    DateTime? completedAt,
  }) {
    return TreatmentStep(
      id: id ?? this.id,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

// ===========================================================================
// TreatmentPlan
// ===========================================================================

class TreatmentPlan {
  final String id;
  final String? plantId;
  final String plantName;
  final String diseaseName;
  final String? diagnosisId;
  final DateTime createdAt;
  final DateTime targetDate;
  final TreatmentStatus status;
  final TreatmentPriority priority;
  final List<TreatmentStep> steps;
  final String notes;

  const TreatmentPlan({
    required this.id,
    this.plantId,
    required this.plantName,
    required this.diseaseName,
    this.diagnosisId,
    required this.createdAt,
    required this.targetDate,
    this.status = TreatmentStatus.belumDimulai,
    this.priority = TreatmentPriority.sedang,
    this.steps = const [],
    this.notes = '',
  });

  TreatmentPlan copyWith({
    String? id,
    String? plantId,
    String? plantName,
    String? diseaseName,
    String? diagnosisId,
    DateTime? createdAt,
    DateTime? targetDate,
    TreatmentStatus? status,
    TreatmentPriority? priority,
    List<TreatmentStep>? steps,
    String? notes,
  }) {
    return TreatmentPlan(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      plantName: plantName ?? this.plantName,
      diseaseName: diseaseName ?? this.diseaseName,
      diagnosisId: diagnosisId ?? this.diagnosisId,
      createdAt: createdAt ?? this.createdAt,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      steps: steps ?? this.steps,
      notes: notes ?? this.notes,
    );
  }

  int get completedSteps => steps.where((s) => s.isCompleted).length;
  int get totalSteps => steps.length;
  double get progressPercent =>
      totalSteps == 0 ? 0.0 : completedSteps / totalSteps;

  bool get isOverdue =>
      targetDate.isBefore(DateTime.now()) &&
      status != TreatmentStatus.selesai &&
      status != TreatmentStatus.dibatalkan;
}

// ===========================================================================
// TreatmentProgress
// ===========================================================================

class TreatmentProgress {
  final String planId;
  final int completedSteps;
  final int totalSteps;
  final DateTime lastUpdated;

  const TreatmentProgress({
    required this.planId,
    required this.completedSteps,
    required this.totalSteps,
    required this.lastUpdated,
  });

  double get progressPercent {
    if (totalSteps == 0) return 0.0;
    return (completedSteps / totalSteps * 100).clamp(0.0, 100.0);
  }
}

// ===========================================================================
// ===========================================================================
// Data Bawaan MyTimo — Rencana Penanganan Terhubung ke Setiap Tanaman
// ===========================================================================

class TreatmentDummyData {
  TreatmentDummyData._();

  static List<TreatmentPlan> get samplePlans => [
        // Plan 1 — Tomat Cherry Blok A (Early Blight)
        TreatmentPlan(
          id: 'tp-001',
          plantId: 'plt_01',
          plantName: 'Tomat Cherry Blok A',
          diseaseName: 'Pemulihan Early Blight Daun Bawah',
          diagnosisId: 'diag_01',
          createdAt: DateTime(2026, 10, 6, 15, 0),
          targetDate: DateTime(2026, 10, 13),
          status: TreatmentStatus.sedangBerjalan,
          priority: TreatmentPriority.tinggi,
          notes: 'Gunakan masker saat semprot, pastikan daun kering.',
          steps: [
            TreatmentStep(
              id: 'step-001-1',
              description: 'Pangkas daun berpenyakit & bakar',
              isCompleted: true,
              completedAt: DateTime(2026, 10, 8, 15, 30),
            ),
            TreatmentStep(
              id: 'step-001-2',
              description: 'Semprot fungisida tembaga 2g/L',
              isCompleted: true,
              completedAt: DateTime(2026, 10, 7, 8, 0),
            ),
            const TreatmentStep(
              id: 'step-001-3',
              description: 'Pengecekan ulang & scan evaluasi',
              isCompleted: false,
            ),
          ],
        ),
        // Plan 2 — Tomat Mawar Bedeng 4 (Late Blight)
        TreatmentPlan(
          id: 'tp-002',
          plantId: 'plt_03',
          plantName: 'Tomat Mawar Bedeng 4',
          diseaseName: 'Sanitasi & Fungisida Late Blight',
          diagnosisId: 'diag_04',
          createdAt: DateTime(2026, 10, 1, 17, 0),
          targetDate: DateTime(2026, 10, 9),
          status: TreatmentStatus.sedangBerjalan,
          priority: TreatmentPriority.mendesak,
          notes: 'Penyakit menyebar cepat akibat cuaca lembab. Pantau intensif.',
          steps: [
            TreatmentStep(
              id: 'step-002-1',
              description: 'Isolasi tanaman yang terinfeksi',
              isCompleted: true,
              completedAt: DateTime(2026, 10, 2, 9, 0),
            ),
            TreatmentStep(
              id: 'step-002-2',
              description: 'Aplikasi fungisida sistemik metalaksil 2g/L',
              isCompleted: true,
              completedAt: DateTime(2026, 10, 4, 8, 30),
            ),
            TreatmentStep(
              id: 'step-002-3',
              description: 'Perbaiki sirkulasi udara antar tanaman',
              isCompleted: true,
              completedAt: DateTime(2026, 10, 6, 10, 0),
            ),
            const TreatmentStep(
              id: 'step-002-4',
              description: 'Monitor dan scan evaluasi lanjutan',
              isCompleted: false,
            ),
          ],
        ),
        // Plan 3 — Tomat Sayur Blok C (Pencegahan Pasca Early Blight)
        TreatmentPlan(
          id: 'tp-003',
          plantId: 'plt_04',
          plantName: 'Tomat Sayur Blok C',
          diseaseName: 'Pencegahan Rutin Spora Jamur',
          diagnosisId: 'diag_03',
          createdAt: DateTime(2026, 9, 19, 8, 0),
          targetDate: DateTime(2026, 10, 10),
          status: TreatmentStatus.selesai,
          priority: TreatmentPriority.rendah,
          notes: 'Pemulihan selesai, tanaman kembali sehat.',
          steps: [
            TreatmentStep(
              id: 'step-003-1',
              description: 'Semprot fungisida preventif tembaga',
              isCompleted: true,
              completedAt: DateTime(2026, 9, 21, 8, 0),
            ),
            TreatmentStep(
              id: 'step-003-2',
              description: 'Rotasi & pembersihan gulma area bedeng',
              isCompleted: true,
              completedAt: DateTime(2026, 9, 25, 9, 30),
            ),
            TreatmentStep(
              id: 'step-003-3',
              description: 'Periksa kondisi mulsa plastik',
              isCompleted: true,
              completedAt: DateTime(2026, 10, 2, 10, 0),
            ),
          ],
        ),
        // Plan 4 — Tomat Servo Bedeng 1 (Pemeliharaan Rutin Tanaman Sehat)
        TreatmentPlan(
          id: 'tp-004',
          plantId: 'plt_02',
          plantName: 'Tomat Servo Bedeng 1',
          diseaseName: 'Pemeliharaan & Nutrisi Vegetatif',
          diagnosisId: 'diag_02',
          createdAt: DateTime(2026, 9, 16, 8, 0),
          targetDate: DateTime(2026, 10, 12),
          status: TreatmentStatus.selesai,
          priority: TreatmentPriority.rendah,
          notes: 'Tanaman dalam kondisi sehat, lanjutkan pemupukan berimbang.',
          steps: [
            TreatmentStep(
              id: 'step-004-1',
              description: 'Pemberian pupuk NPK seimbang fase vegetatif',
              isCompleted: true,
              completedAt: DateTime(2026, 9, 20, 7, 30),
            ),
            TreatmentStep(
              id: 'step-004-2',
              description: 'Pemeriksaan drainase bedeng 01',
              isCompleted: true,
              completedAt: DateTime(2026, 10, 4, 9, 30),
            ),
          ],
        ),
      ];
}
