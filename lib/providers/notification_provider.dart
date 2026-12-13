import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/notification_item_model.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final List<AppNotificationItem> _items = [];
  String _userId = DatabaseHelper.demoUserId;

  NotificationProvider() {
    NotificationService.instance.onDataChanged = loadFromDatabase;
    loadFromDatabase();
  }

  String get userId => _userId;
  List<AppNotificationItem> get items => List.unmodifiable(_items);
  int get unreadCount => _items.where((e) => !e.isRead).length;

  Future<void> syncUser(String userId) async {
    if (_userId == userId) return;
    _userId = userId;
    await loadFromDatabase();
  }

  Future<void> loadFromDatabase() async {
    if (kIsWeb) return;
    try {
      final rows = await DatabaseHelper.instance.queryWhere(
        'notifications',
        where: 'user_id = ?',
        whereArgs: [_userId],
        orderBy: 'created_at DESC',
      );
      _items
        ..clear()
        ..addAll(rows.map(AppNotificationItem.fromMap));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAsRead(int id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1 && !_items[idx].isRead) {
      _items[idx] = _items[idx].copyWith(isRead: true);
      notifyListeners();
    }
    await NotificationService.instance.markAsRead(id);
  }

  Future<void> markAllAsRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(isRead: true);
    }
    notifyListeners();
    await NotificationService.instance.markAllAsRead(_userId);
  }

  Future<void> deleteNotification(int id) async {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
    await NotificationService.instance.cancelById(id);
  }
}
