import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/treatment_model.dart';

/// Provider untuk modul Treatment & Prevention Management
/// Anggota 3: Athaya Nasywa Mahira - 2411523028
class TreatmentProvider extends ChangeNotifier {
  List<TreatmentPlan> _plans = [];

  TreatmentProvider() {
    _plans = List.from(TreatmentDummyData.samplePlans);
    initFromDatabase();
  }

  /// Muat rencana penanganan beserta langkahnya dari SQLite;
  /// seed data dummy awal jika tabel `treatment_plans` masih kosong.
  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      final planRows = await DatabaseHelper.instance.queryAll(
        'treatment_plans',
        orderBy: 'created_at DESC',
      );
      if (planRows.isEmpty) {
        for (final plan in TreatmentDummyData.samplePlans) {
          await _insertPlanToDb(plan);
        }
        return;
      }

      final loadedPlans = <TreatmentPlan>[];
      for (final row in planRows) {
        final planId = row['id'] as String;
        final stepRows = await DatabaseHelper.instance.queryWhere(
          'treatment_steps',
          where: 'plan_id = ?',
          whereArgs: [planId],
          orderBy: 'step_order ASC',
        );
        loadedPlans.add(_planFromRow(row, stepRows));
      }

      _plans = loadedPlans;
      notifyListeners();
    } catch (_) {
      // Fallback aman saat berjalan di lingkungan unit/widget test tanpa sqflite
    }
  }

  Future<String?> _resolvePlantId(String plantName) async {
    try {
      final rows = await DatabaseHelper.instance.queryWhere(
        'plants',
        where: 'LOWER(name) = LOWER(?)',
        whereArgs: [plantName.trim()],
      );
      if (rows.isNotEmpty) {
        return rows.first['id'] as String;
      }
    } catch (_) {}
    return null;
  }

  TreatmentPlan _planFromRow(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> stepRows,
  ) {
    final statusName = (row['status'] as String?) ?? '';
    final priorityName = (row['priority'] as String?) ?? '';
    final createdAt = DateTime.tryParse((row['created_at'] as String?) ?? '') ??
        DateTime.now();
    final targetDate =
        DateTime.tryParse((row['target_date'] as String?) ?? '') ??
            DateTime.now().add(const Duration(days: 7));

    final steps = stepRows.map((s) {
      final completedAtStr = s['completed_at'] as String?;
      return TreatmentStep(
        id: s['id'] as String,
        description: s['description'] as String,
        isCompleted: (s['is_completed'] as int?) == 1,
        completedAt: completedAtStr != null && completedAtStr.isNotEmpty
            ? DateTime.tryParse(completedAtStr)
            : null,
      );
    }).toList();

    return TreatmentPlan(
      id: row['id'] as String,
      plantName: row['plant_name'] as String,
      diseaseName: row['disease_name'] as String,
      diagnosisId: row['diagnosis_id'] as String?,
      createdAt: createdAt,
      targetDate: targetDate,
      status: TreatmentStatus.values.firstWhere(
        (e) => e.name == statusName,
        orElse: () => TreatmentStatus.belumDimulai,
      ),
      priority: TreatmentPriority.values.firstWhere(
        (e) => e.name == priorityName,
        orElse: () => TreatmentPriority.sedang,
      ),
      steps: steps,
      notes: (row['notes'] as String?) ?? '',
    );
  }

  // =========================================================================
  // Getters
  // =========================================================================

  List<TreatmentPlan> get plans => List.unmodifiable(_plans);

  List<TreatmentPlan> get activePlans => _plans
      .where((p) =>
          p.status == TreatmentStatus.sedangBerjalan ||
          p.status == TreatmentStatus.belumDimulai)
      .toList();

  List<TreatmentPlan> get completedPlans =>
      _plans.where((p) => p.status == TreatmentStatus.selesai).toList();

  List<TreatmentPlan> get overduePlans =>
      _plans.where((p) => p.isOverdue).toList();

  // =========================================================================
  // CRUD Operations
  // =========================================================================

  void createPlan(TreatmentPlan plan) {
    _plans.insert(0, plan);
    notifyListeners();
    _insertPlanToDb(plan);
  }

  Future<void> _insertPlanToDb(TreatmentPlan plan) async {
    if (kIsWeb) return;
    try {
      final plantId = await _resolvePlantId(plan.plantName);
      await DatabaseHelper.instance.insert('treatment_plans', {
        'id': plan.id,
        'plant_id': plantId,
        'plant_name': plan.plantName,
        'disease_name': plan.diseaseName,
        'diagnosis_id': plan.diagnosisId,
        'status': plan.status.name,
        'priority': plan.priority.name,
        'notes': plan.notes,
        'created_at': plan.createdAt.toIso8601String(),
        'target_date': plan.targetDate.toIso8601String(),
      });

      for (var i = 0; i < plan.steps.length; i++) {
        final step = plan.steps[i];
        await DatabaseHelper.instance.insert('treatment_steps', {
          'id': step.id,
          'plan_id': plan.id,
          'description': step.description,
          'is_completed': step.isCompleted ? 1 : 0,
          'completed_at': step.completedAt?.toIso8601String(),
          'step_order': i,
        });
      }
    } catch (_) {}
  }

  void updatePlan(TreatmentPlan updatedPlan) {
    final index = _plans.indexWhere((p) => p.id == updatedPlan.id);
    if (index != -1) {
      _plans[index] = updatedPlan;
      notifyListeners();
      _updatePlanInDb(updatedPlan);
    }
  }

  Future<void> _updatePlanInDb(TreatmentPlan plan) async {
    if (kIsWeb) return;
    try {
      final plantId = await _resolvePlantId(plan.plantName);
      await DatabaseHelper.instance.updateById('treatment_plans', plan.id, {
        'plant_id': plantId,
        'plant_name': plan.plantName,
        'disease_name': plan.diseaseName,
        'diagnosis_id': plan.diagnosisId,
        'status': plan.status.name,
        'priority': plan.priority.name,
        'notes': plan.notes,
        'target_date': plan.targetDate.toIso8601String(),
      });

      final db = await DatabaseHelper.instance.database;
      await db.delete(
        'treatment_steps',
        where: 'plan_id = ?',
        whereArgs: [plan.id],
      );
      for (var i = 0; i < plan.steps.length; i++) {
        final step = plan.steps[i];
        await DatabaseHelper.instance.insert('treatment_steps', {
          'id': step.id,
          'plan_id': plan.id,
          'description': step.description,
          'is_completed': step.isCompleted ? 1 : 0,
          'completed_at': step.completedAt?.toIso8601String(),
          'step_order': i,
        });
      }
    } catch (_) {}
  }

  void deletePlan(String planId) {
    _plans.removeWhere((p) => p.id == planId);
    notifyListeners();
    _deletePlanFromDb(planId);
  }

  Future<void> _deletePlanFromDb(String planId) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.deleteById('treatment_plans', planId);
    } catch (_) {}
  }

  TreatmentPlan? getPlanById(String planId) {
    try {
      return _plans.firstWhere((p) => p.id == planId);
    } catch (_) {
      return null;
    }
  }

  // =========================================================================
  // Step Operations
  // =========================================================================

  void updateStepStatus(String planId, String stepId, bool isCompleted) {
    final planIndex = _plans.indexWhere((p) => p.id == planId);
    if (planIndex == -1) return;

    final plan = _plans[planIndex];
    final updatedSteps = plan.steps.map((step) {
      if (step.id == stepId) {
        return step.copyWith(
          isCompleted: isCompleted,
          completedAt: isCompleted ? DateTime.now() : null,
        );
      }
      return step;
    }).toList();

    final allCompleted = updatedSteps.every((s) => s.isCompleted);
    final anyCompleted = updatedSteps.any((s) => s.isCompleted);
    TreatmentStatus newStatus = plan.status;

    if (allCompleted) {
      newStatus = TreatmentStatus.selesai;
    } else if (anyCompleted && plan.status == TreatmentStatus.belumDimulai) {
      newStatus = TreatmentStatus.sedangBerjalan;
    }

    _plans[planIndex] = plan.copyWith(steps: updatedSteps, status: newStatus);
    notifyListeners();
    _updateStepInDb(
      planId,
      stepId,
      isCompleted,
      isCompleted ? DateTime.now() : null,
      newStatus,
    );
  }

  Future<void> _updateStepInDb(
    String planId,
    String stepId,
    bool isCompleted,
    DateTime? completedAt,
    TreatmentStatus newStatus,
  ) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.updateById('treatment_steps', stepId, {
        'is_completed': isCompleted ? 1 : 0,
        'completed_at': completedAt?.toIso8601String(),
      });
      await DatabaseHelper.instance.updateById('treatment_plans', planId, {
        'status': newStatus.name,
      });
    } catch (_) {}
  }

  // =========================================================================
  // Progress
  // =========================================================================

  TreatmentProgress getProgressForPlan(String planId) {
    final plan = getPlanById(planId);
    if (plan == null) {
      return TreatmentProgress(
        planId: planId,
        completedSteps: 0,
        totalSteps: 0,
        lastUpdated: DateTime.now(),
      );
    }

    final completed = plan.steps.where((s) => s.isCompleted).length;
    DateTime lastUpdated = plan.createdAt;
    for (final step in plan.steps) {
      if (step.completedAt != null && step.completedAt!.isAfter(lastUpdated)) {
        lastUpdated = step.completedAt!;
      }
    }

    return TreatmentProgress(
      planId: planId,
      completedSteps: completed,
      totalSteps: plan.steps.length,
      lastUpdated: lastUpdated,
    );
  }

  // =========================================================================
  // Utility
  // =========================================================================

  String generateId() => 'tp-${DateTime.now().millisecondsSinceEpoch}';

  String generateStepId() => 'step-${DateTime.now().millisecondsSinceEpoch}';
}

