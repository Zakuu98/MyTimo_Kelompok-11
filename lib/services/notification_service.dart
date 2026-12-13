import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/database_helper.dart';
import '../models/treatment_model.dart';
import '../providers/plant_provider.dart';
import '../providers/scan_history_provider.dart';
import '../providers/treatment_provider.dart';
import '../screens/monitoring/monitoring_dashboard_screen.dart';
import '../screens/monitoring/repositories/monitoring_record_repository_interface.dart';
import '../screens/monitoring/repositories/shared_state_monitoring_repositories.dart';
import '../screens/scan/camera_scan_screen.dart';
import '../screens/scan/photo_preview_screen.dart';
import '../screens/scan/scan_history_detail_screen.dart';
import '../screens/scan/scan_history_screen.dart';
import '../screens/treatment/treatment_plan_screen.dart';
import '../screens/treatment/treatment_progress_screen.dart';

class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _pendingLaunchPayload;
  VoidCallback? onDataChanged;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'mytimo_channel_id',
    'MyTimo Notifikasi',
    channelDescription: 'Notifikasi pengingat dan hasil diagnosis MyTimo',
    importance: Importance.max,
    priority: Priority.high,
  );

  static const NotificationDetails _platformDetails =
      NotificationDetails(android: _androidDetails);

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {}

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          handleNotificationTap(response.payload);
        },
      );

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _pendingLaunchPayload = launchDetails?.notificationResponse?.payload;
      }
      _initialized = true;
    } catch (_) {}
  }

  void processPendingLaunchPayloadIfReady() {
    if (_pendingLaunchPayload == null) return;
    final payload = _pendingLaunchPayload;
    _pendingLaunchPayload = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      handleNotificationTap(payload);
    });
  }

  Future<int?> showInstantNotification({
    required String userId,
    required String module,
    required String entityId,
    required String title,
    required String body,
    required String targetRoute,
    String? plantId,
    Map<String, dynamic>? extraPayload,
  }) async {
    if (kIsWeb) return null;
    try {
      await initialize();
      final payloadMap = <String, dynamic>{
        'module': module,
        'entityId': entityId,
        'plantId': plantId ?? '',
        'targetRoute': targetRoute,
        ...?extraPayload,
      };
      final payloadStr = jsonEncode(payloadMap);
      final now = DateTime.now().toIso8601String();
      final notifId = await DatabaseHelper.instance.insert('notifications', {
        'user_id': userId,
        'module': module,
        'entity_id': entityId,
        'title': title,
        'body': body,
        'payload': payloadStr,
        'plant_id': plantId,
        'target_route': targetRoute,
        'is_read': 0,
        'status': 'sent',
        'scheduled_at': now,
        'created_at': now,
      });

      final fullPayload = jsonEncode({
        ...payloadMap,
        'notificationId': notifId,
      });
      await DatabaseHelper.instance.updateWhere(
        'notifications',
        {'payload': fullPayload},
        where: 'id = ?',
        whereArgs: [notifId],
      );

      try {
        await _plugin.show(
          notifId,
          title,
          body,
          _platformDetails,
          payload: fullPayload,
        );
      } catch (_) {}

      onDataChanged?.call();
      return notifId;
    } catch (_) {
      return null;
    }
  }

  Future<int?> scheduleNotification({
    required String userId,
    required String module,
    required String entityId,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String targetRoute,
    String? plantId,
    Map<String, dynamic>? extraPayload,
  }) async {
    if (kIsWeb) return null;
    try {
      await initialize();
      await cancelForEntity(module: module, entityId: entityId, userId: userId);

      final effectiveTime = scheduledAt.isAfter(DateTime.now())
          ? scheduledAt
          : DateTime.now().add(const Duration(seconds: 5));

      final payloadMap = <String, dynamic>{
        'module': module,
        'entityId': entityId,
        'plantId': plantId ?? '',
        'targetRoute': targetRoute,
        ...?extraPayload,
      };
      final now = DateTime.now().toIso8601String();
      final notifId = await DatabaseHelper.instance.insert('notifications', {
        'user_id': userId,
        'module': module,
        'entity_id': entityId,
        'title': title,
        'body': body,
        'payload': jsonEncode(payloadMap),
        'plant_id': plantId,
        'target_route': targetRoute,
        'is_read': 0,
        'status': 'scheduled',
        'scheduled_at': effectiveTime.toIso8601String(),
        'created_at': now,
      });

      final fullPayload = jsonEncode({
        ...payloadMap,
        'notificationId': notifId,
      });
      await DatabaseHelper.instance.updateWhere(
        'notifications',
        {'payload': fullPayload},
        where: 'id = ?',
        whereArgs: [notifId],
      );

      try {
        final tzDate = tz.TZDateTime.from(effectiveTime, tz.local);
        await _plugin.zonedSchedule(
          notifId,
          title,
          body,
          tzDate,
          _platformDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: fullPayload,
        );
      } catch (_) {}

      onDataChanged?.call();
      return notifId;
    } catch (_) {
      return null;
    }
  }

  Future<void> cancelForEntity({
    required String module,
    required String entityId,
    String? userId,
  }) async {
    if (kIsWeb) return;
    try {
      final rows = userId != null
          ? await DatabaseHelper.instance.queryWhere(
              'notifications',
              where: 'module = ? AND entity_id = ? AND user_id = ? AND status = ?',
              whereArgs: [module, entityId, userId, 'scheduled'],
            )
          : await DatabaseHelper.instance.queryWhere(
              'notifications',
              where: 'module = ? AND entity_id = ? AND status = ?',
              whereArgs: [module, entityId, 'scheduled'],
            );

      for (final row in rows) {
        final id = (row['id'] as num).toInt();
        try {
          await _plugin.cancel(id);
        } catch (_) {}
      }

      if (userId != null) {
        await DatabaseHelper.instance.deleteWhere(
          'notifications',
          where: 'module = ? AND entity_id = ? AND user_id = ? AND status = ?',
          whereArgs: [module, entityId, userId, 'scheduled'],
        );
      } else {
        await DatabaseHelper.instance.deleteWhere(
          'notifications',
          where: 'module = ? AND entity_id = ? AND status = ?',
          whereArgs: [module, entityId, 'scheduled'],
        );
      }
      onDataChanged?.call();
    } catch (_) {}
  }

  Future<void> cancelById(int id) async {
    if (kIsWeb) return;
    try {
      try {
        await _plugin.cancel(id);
      } catch (_) {}
      await DatabaseHelper.instance.deleteWhere(
        'notifications',
        where: 'id = ?',
        whereArgs: [id],
      );
      onDataChanged?.call();
    } catch (_) {}
  }

  Future<void> markAsRead(int id) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.updateWhere(
        'notifications',
        {'is_read': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
      onDataChanged?.call();
    } catch (_) {}
  }

  Future<void> markAllAsRead(String userId) async {
    if (kIsWeb) return;
    try {
      await DatabaseHelper.instance.updateWhere(
        'notifications',
        {'is_read': 1},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      onDataChanged?.call();
    } catch (_) {}
  }

  Future<void> handleNotificationTap(String? rawPayload) async {
    if (rawPayload == null || rawPayload.isEmpty) return;
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is! Map<String, dynamic>) return;
      data = decoded;
    } catch (_) {
      return;
    }

    final notifId = data['notificationId'];
    if (notifId is num) {
      await markAsRead(notifId.toInt());
    }

    final nav = navigatorKey.currentState;
    final ctx = navigatorKey.currentContext;
    if (nav == null || ctx == null || !ctx.mounted) {
      _pendingLaunchPayload = rawPayload;
      return;
    }

    final module = (data['module'] as String?) ?? '';
    final plantId = (data['plantId'] as String?) ?? '';
    final entityId = (data['entityId'] as String?) ?? '';
    final plantName = data['plantName'] as String?;
    final imagePath = data['imagePath'] as String?;
    final notes = data['notes'] as String?;

    if (module == 'modul_1') {
      var resolvedPlantName = plantName;
      if ((resolvedPlantName == null || resolvedPlantName.trim().isEmpty) &&
          plantId.isNotEmpty) {
        try {
          final plants = ctx.read<PlantProvider>().plants;
          final matched = plants.where((p) => p.id == plantId);
          if (matched.isNotEmpty) {
            resolvedPlantName = matched.first.name;
          }
        } catch (_) {}
      }
      final hasValidImage = imagePath != null &&
          imagePath.isNotEmpty &&
          (imagePath.startsWith('assets/') ||
              (!kIsWeb && File(imagePath).existsSync()));
      if (hasValidImage) {
        nav.push(
          MaterialPageRoute(
            builder: (_) => PhotoPreviewScreen(
              imagePath: imagePath,
              plantName: resolvedPlantName,
              leafConditionNotes: notes,
            ),
          ),
        );
      } else {
        nav.push(
          MaterialPageRoute(
            builder: (_) => CameraScanScreen(
              plantName: resolvedPlantName,
            ),
          ),
        );
      }
      return;
    }

    if (module == 'modul_2') {
      final confidence = (data['confidence'] as num?)?.toDouble() ?? 100.0;
      if (confidence < 60 && imagePath != null && imagePath.isNotEmpty) {
        nav.push(
          MaterialPageRoute(
            builder: (_) => PhotoPreviewScreen(
              imagePath: imagePath,
              plantName: plantName,
              leafConditionNotes: notes,
            ),
          ),
        );
        return;
      }

      ScanHistoryItem? item;
      try {
        final scanProvider = ctx.read<ScanHistoryProvider>();
        final matched = scanProvider.items.where((s) => s.id == entityId);
        if (matched.isNotEmpty) {
          item = matched.first;
        }
      } catch (_) {}

      if (item != null) {
        nav.push(
          MaterialPageRoute(
            builder: (_) => ScanHistoryDetailScreen(item: item!),
          ),
        );
      } else {
        nav.push(
          MaterialPageRoute(
            builder: (_) => const ScanHistoryScreen(),
          ),
        );
      }
      return;
    }

    if (module == 'modul_3') {
      TreatmentPlan? plan;
      try {
        plan = ctx.read<TreatmentProvider>().getPlanById(entityId);
      } catch (_) {}

      if (plan != null) {
        nav.push(
          MaterialPageRoute(
            builder: (_) => TreatmentProgressScreen(planId: plan!.id),
          ),
        );
      } else {
        nav.push(
          MaterialPageRoute(
            builder: (_) => const TreatmentPlanScreen(),
          ),
        );
      }
      return;
    }

    if (module == 'modul_4') {
      try {
        final plantProvider = ctx.read<PlantProvider>();
        final scanProvider = ctx.read<ScanHistoryProvider>();
        final treatmentProvider = ctx.read<TreatmentProvider>();
        nav.push(
          MaterialPageRoute(
            builder: (_) => MonitoringDashboardScreen(
              initialPlantId: plantId.isNotEmpty ? plantId : null,
              plantRepository: SharedPlantRepository(
                plantProvider: plantProvider,
                scanHistoryProvider: scanProvider,
              ),
              scanCountRepository: SharedScanCountRepository(
                plantProvider: plantProvider,
                scanHistoryProvider: scanProvider,
              ),
              diagnosisRepository: SharedDiagnosisRepository(
                plantProvider: plantProvider,
                scanHistoryProvider: scanProvider,
              ),
              treatmentRepository: SharedTreatmentRepository(
                plantProvider: plantProvider,
                treatmentProvider: treatmentProvider,
              ),
              recordRepository: InMemoryMonitoringRecordRepository.shared,
            ),
          ),
        );
      } catch (_) {}
    }
  }
}
