import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/treatment_model.dart';
import '../services/notification_service.dart';

class TreatmentProvider extends ChangeNotifier {
  static final Set<String> builtInPlanIds =
      TreatmentDummyData.samplePlans.map((p) => p.id).toSet();

  List<TreatmentPlan> _plans = [];
  final Map<String, List<TreatmentPlan>> _personalByUser = {};
  String _userId = DatabaseHelper.demoUserId;

  TreatmentProvider() {
    _plans = List.from(TreatmentDummyData.samplePlans);
    initFromDatabase();
  }

  String get userId => _userId;

  final List<TreatmentPlan> _builtInPlansState =
      List<TreatmentPlan>.from(TreatmentDummyData.samplePlans);

  bool isBuiltInPlan(String id) => builtInPlanIds.contains(id);

  static TreatmentStatus computeAutoStatus(TreatmentPlan plan) {
    if (plan.totalSteps > 0 && plan.completedSteps == plan.totalSteps) {
      return TreatmentStatus.selesai;
    }
    if (plan.completedSteps > 0) {
      return TreatmentStatus.sedangBerjalan;
    }
    return TreatmentStatus.belumDimulai;
  }

  List<TreatmentPlan> _composeVisiblePlans(String userId) {
    if (userId == DatabaseHelper.demoUserId) {
      return List.from(_builtInPlansState);
    }
    final personal = _personalByUser[userId] ?? const <TreatmentPlan>[];
    return <TreatmentPlan>[...personal, ..._builtInPlansState];
  }

  Future<void> syncUser(String userId) async {
    if (_userId == userId) return;
    _userId = userId;
    _plans = _composeVisiblePlans(userId);
    notifyListeners();
    await initFromDatabase();
  }

  Future<void> initFromDatabase() async {
    if (kIsWeb) return;
    try {
      await _seedBuiltInPlansIfNeeded();

      final planRows = await DatabaseHelper.instance.queryWhere(
        'treatment_plans',
        where: 'user_id IN (?, ?)',
        whereArgs: [DatabaseHelper.demoUserId, _userId],
        orderBy: 'created_at DESC',
      );

      final personalLoaded = <TreatmentPlan>[];
      final builtInLoaded = <TreatmentPlan>[];
      for (final row in planRows) {
        final planId = row['id'] as String;
        final stepRows = await DatabaseHelper.instance.queryWhere(
          'treatment_steps',
          where: 'plan_id = ?',
          whereArgs: [planId],
          orderBy: 'step_order ASC',
        );
        final plan = _planFromRow(row, stepRows);
        final rowUserId = (row['user_id'] as String?) ?? DatabaseHelper.demoUserId;
        if (rowUserId == DatabaseHelper.demoUserId) {
          builtInLoaded.add(plan);
        } else {
          personalLoaded.add(plan);
        }
      }

      if (_userId != DatabaseHelper.demoUserId) {
        _personalByUser[_userId] = personalLoaded;
      }

      _builtInPlansState
        ..clear()
        ..addAll(builtInLoaded);

      _plans = <TreatmentPlan>[
        ...personalLoaded,
        ...builtInLoaded,
      ];
      notifyListeners();
    } catch (_) {
    }
  }

  Future<void> _seedBuiltInPlansIfNeeded() async {
    final alreadySeeded =
        await DatabaseHelper.instance.getMeta('seeded_treatments');
    if (alreadySeeded == '1') return;

    final existingRows = await DatabaseHelper.instance.queryWhere(
      'treatment_plans',
      where: 'user_id = ?',
      whereArgs: [DatabaseHelper.demoUserId],
    );
    final existingIds = existingRows.map((r) => r['id'] as String).toSet();

    for (final plan in TreatmentDummyData.samplePlans) {
      if (!existingIds.contains(plan.id)) {
        await _insertPlanToDb(plan, userIdOverride: DatabaseHelper.demoUserId);
      }
    }
    await DatabaseHelper.instance.setMeta('seeded_treatments', '1');
  }

  Future<String?> _resolvePlantId(String plantName) async {
    try {
      final rows = await DatabaseHelper.instance.queryWhere(
        'plants',
        where: 'LOWER(name) = LOWER(?) AND user_id IN (?, ?)',
        whereArgs: [plantName.trim(), DatabaseHelper.demoUserId, _userId],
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
        (DateTime.tryParse((row['target_date'] as String?) ?? '') ??
                DateTime.now().add(const Duration(days: 7)))
            .toLocal();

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
      plantId: row['plant_id'] as String?,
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

  List<TreatmentPlan> getPlansForPlant({
    String? plantId,
    required String plantName,
  }) {
    return _plans.where((p) {
      if (plantId != null &&
          plantId.isNotEmpty &&
          p.plantId != null &&
          p.plantId!.isNotEmpty) {
        return p.plantId == plantId;
      }
      return p.plantName.toLowerCase() == plantName.toLowerCase();
    }).toList();
  }

  void createPlan(TreatmentPlan plan, {DateTime? reminderAt}) {
    _plans.insert(0, plan);
    if (_userId != DatabaseHelper.demoUserId) {
      final list = _personalByUser.putIfAbsent(_userId, () => <TreatmentPlan>[]);
      list.insert(0, plan);
    }
    notifyListeners();
    _insertPlanToDb(plan, reminderAt: reminderAt);
  }

  Future<void> _insertPlanToDb(
    TreatmentPlan plan, {
    String? userIdOverride,
    DateTime? reminderAt,
  }) async {
    if (kIsWeb) return;
    try {
      final plantId =
          plan.plantId ?? await _resolvePlantId(plan.plantName);
      final ownerId = userIdOverride ?? _userId;
      await DatabaseHelper.instance.insertIgnore('treatment_plans', {
        'id': plan.id,
        'user_id': ownerId,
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
        await DatabaseHelper.instance.insertIgnore('treatment_steps', {
          'id': step.id,
          'plan_id': plan.id,
          'description': step.description,
          'is_completed': step.isCompleted ? 1 : 0,
          'completed_at': step.completedAt?.toIso8601String(),
          'step_order': i,
        });
      }

      if (reminderAt != null && userIdOverride == null) {
        await NotificationService.instance.scheduleNotification(
          userId: ownerId,
          module: 'modul_3',
          entityId: plan.id,
          plantId: plantId,
          title: 'Pengingat Penanganan: ${plan.plantName}',
          body: 'Waktunya tindakan "${plan.diseaseName}". Ketuk untuk lihat langkah & perbarui progres.',
          scheduledAt: reminderAt,
          targetRoute: '/treatment/progress',
        );
      }
    } catch (_) {}
  }

  bool updatePlan(
    TreatmentPlan updatedPlan, {
    DateTime? reminderAt,
    bool cancelReminder = false,
  }) {
    final index = _plans.indexWhere((p) => p.id == updatedPlan.id);
    if (index == -1) return false;
    final normalizedPlan = updatedPlan.copyWith(
      status: computeAutoStatus(updatedPlan),
    );
    _plans[index] = normalizedPlan;

    final builtInIdx =
        _builtInPlansState.indexWhere((p) => p.id == normalizedPlan.id);
    if (builtInIdx != -1) {
      _builtInPlansState[builtInIdx] = normalizedPlan;
    }

    final personalList = _personalByUser[_userId];
    if (personalList != null) {
      final pIdx = personalList.indexWhere((p) => p.id == normalizedPlan.id);
      if (pIdx != -1) personalList[pIdx] = normalizedPlan;
    }
    notifyListeners();
    _updatePlanInDb(
      normalizedPlan,
      reminderAt: reminderAt,
      cancelReminder: cancelReminder,
    );
    return true;
  }

  Future<void> _updatePlanInDb(
    TreatmentPlan plan, {
    DateTime? reminderAt,
    bool cancelReminder = false,
  }) async {
    if (kIsWeb) return;
    try {
      final plantId =
          plan.plantId ?? await _resolvePlantId(plan.plantName);
      final ownerUserId =
          isBuiltInPlan(plan.id) ? DatabaseHelper.demoUserId : _userId;
      await DatabaseHelper.instance.updateWhere(
        'treatment_plans',
        {
          'user_id': ownerUserId,
          'plant_id': plantId,
          'plant_name': plan.plantName,
          'disease_name': plan.diseaseName,
          'diagnosis_id': plan.diagnosisId,
          'status': plan.status.name,
          'priority': plan.priority.name,
          'notes': plan.notes,
          'target_date': plan.targetDate.toIso8601String(),
        },
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [plan.id, DatabaseHelper.demoUserId, _userId],
      );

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

      if (cancelReminder || plan.status == TreatmentStatus.selesai) {
        await NotificationService.instance.cancelForEntity(
          module: 'modul_3',
          entityId: plan.id,
        );
      } else if (reminderAt != null) {
        await NotificationService.instance.scheduleNotification(
          userId: _userId,
          module: 'modul_3',
          entityId: plan.id,
          plantId: plantId,
          title: 'Pengingat Penanganan: ${plan.plantName}',
          body: 'Waktunya tindakan "${plan.diseaseName}". Ketuk untuk lihat langkah & perbarui progres.',
          scheduledAt: reminderAt,
          targetRoute: '/treatment/progress',
        );
      }
    } catch (_) {}
  }

  bool deletePlan(String planId) {
    final before = _plans.length;
    _plans.removeWhere((p) => p.id == planId);
    _builtInPlansState.removeWhere((p) => p.id == planId);
    _personalByUser[_userId]?.removeWhere((p) => p.id == planId);
    if (_plans.length == before) return false;
    notifyListeners();
    _deletePlanFromDb(planId);
    return true;
  }

  Future<void> _deletePlanFromDb(String planId) async {
    if (kIsWeb) return;
    try {
      await NotificationService.instance.cancelForEntity(
        module: 'modul_3',
        entityId: planId,
      );
      await DatabaseHelper.instance.deleteWhere(
        'treatment_plans',
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [planId, DatabaseHelper.demoUserId, _userId],
      );
    } catch (_) {}
  }

  TreatmentPlan? getPlanById(String planId) {
    try {
      return _plans.firstWhere((p) => p.id == planId);
    } catch (_) {
      return null;
    }
  }

  bool updateStepStatus(String planId, String stepId, bool isCompleted) {
    final planIndex = _plans.indexWhere((p) => p.id == planId);
    if (planIndex == -1) return false;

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

    final allCompleted =
        updatedSteps.isNotEmpty && updatedSteps.every((s) => s.isCompleted);
    final anyCompleted = updatedSteps.any((s) => s.isCompleted);
    final TreatmentStatus newStatus = allCompleted
        ? TreatmentStatus.selesai
        : (anyCompleted
            ? TreatmentStatus.sedangBerjalan
            : TreatmentStatus.belumDimulai);

    final updatedPlan = plan.copyWith(steps: updatedSteps, status: newStatus);
    _plans[planIndex] = updatedPlan;

    final builtInIdx =
        _builtInPlansState.indexWhere((p) => p.id == planId);
    if (builtInIdx != -1) {
      _builtInPlansState[builtInIdx] = updatedPlan;
    }

    final personalList = _personalByUser[_userId];
    if (personalList != null) {
      final pIdx = personalList.indexWhere((p) => p.id == planId);
      if (pIdx != -1) personalList[pIdx] = updatedPlan;
    }
    notifyListeners();
    _updateStepInDb(
      planId,
      stepId,
      isCompleted,
      isCompleted ? DateTime.now() : null,
      newStatus,
    );
    return true;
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
      await DatabaseHelper.instance.updateWhere(
        'treatment_steps',
        {
          'is_completed': isCompleted ? 1 : 0,
          'completed_at': completedAt?.toIso8601String(),
        },
        where: 'id = ? AND plan_id = ?',
        whereArgs: [stepId, planId],
      );
      await DatabaseHelper.instance.updateWhere(
        'treatment_plans',
        {'status': newStatus.name},
        where: 'id = ? AND user_id IN (?, ?)',
        whereArgs: [planId, DatabaseHelper.demoUserId, _userId],
      );
      if (newStatus == TreatmentStatus.selesai) {
        await NotificationService.instance.cancelForEntity(
          module: 'modul_3',
          entityId: planId,
        );
      }
    } catch (_) {}
  }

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

  String generateId() => 'tp-${DateTime.now().millisecondsSinceEpoch}';

  String generateStepId() => 'step-${DateTime.now().millisecondsSinceEpoch}';
}

