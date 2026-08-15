import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../models/notification_model.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final List<NotificationModel> _notifications = [];
  final StreamController<NotificationModel> _notificationStream =
      StreamController<NotificationModel>.broadcast();

  Stream<NotificationModel> get notificationStream =>
      _notificationStream.stream;
  List<NotificationModel> get notifications =>
      List.unmodifiable(_notifications);
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Function(NotificationModel)? onNotificationTap;

  Future<void> initialize() async {
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const linuxSettings = LinuxInitializationSettings(
        defaultActionName: 'OK',
      );

      const settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
        linux: linuxSettings,
      );

      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: _onNotificationResponse,
      );
    } catch (e) {
      debugPrint('⚠️ Notificações não disponíveis nesta plataforma: $e');
    }
  }

  void _onNotificationResponse(NotificationResponse response) {
    final id = int.tryParse(response.payload ?? '');
    if (id != null && onNotificationTap != null) {
      final notification = _notifications.firstWhere(
        (n) => n.id == id,
        orElse: () => _notifications.first,
      );
      onNotificationTap!(notification);
    }
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationPriority priority = NotificationPriority.medium,
    DateTime? scheduledDate,
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        'finances_pro_channel',
        'Notificações Financeiras',
        channelDescription: 'Alertas importantes sobre suas finanças',
        importance: _getAndroidImportance(priority),
        priority: _getAndroidPriority(priority),
        icon: '@mipmap/ic_launcher',
        color: _getPriorityColor(priority),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const linuxDetails = LinuxNotificationDetails(
        urgency: LinuxNotificationUrgency.normal,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
        linux: linuxDetails,
      );

      if (scheduledDate != null) {
        final tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);

        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzDateTime,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: payload,
        );
      } else {
        await _plugin.show(id, title, body, details, payload: payload);
      }
    } catch (e) {
      debugPrint('⚠️ Erro ao mostrar notificação: $e');
    }
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    NotificationPriority priority = NotificationPriority.medium,
  }) async {
    await showNotification(
      id: id,
      title: title,
      body: body,
      payload: payload,
      priority: priority,
      scheduledDate: scheduledDate,
    );
  }

  Future<void> cancelNotification(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('⚠️ Erro ao cancelar notificação: $e');
    }
  }

  Future<void> cancelAllNotifications() async {
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('⚠️ Erro ao cancelar notificações: $e');
    }
  }

  Future<void> cancelPendingNotificationsByType(String relatedType) async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.payload?.contains(relatedType) == true) {
          await _plugin.cancel(request.id);
        }
      }
    } catch (e) {
      debugPrint('⚠️ Erro ao cancelar notificações por tipo: $e');
    }
  }

  void addNotification(NotificationModel notification) {
    _notifications.insert(0, notification);
    _notificationStream.add(notification);
  }

  void markAsRead(int id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      _notificationStream.add(_notifications[index]);
    }
  }

  void markAllAsRead() {
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    if (_notifications.isNotEmpty) {
      _notificationStream.add(_notifications.first);
    }
  }

  void deleteNotification(int id) {
    _notifications.removeWhere((n) => n.id == id);
    cancelNotification(id);
  }

  void clearAll() {
    _notifications.clear();
    cancelAllNotifications();
  }

  Importance _getAndroidImportance(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return Importance.max;
      case NotificationPriority.high:
        return Importance.high;
      case NotificationPriority.medium:
        return Importance.defaultImportance;
      case NotificationPriority.low:
        return Importance.low;
    }
  }

  Priority _getAndroidPriority(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return Priority.max;
      case NotificationPriority.high:
        return Priority.high;
      case NotificationPriority.medium:
        return Priority.defaultPriority;
      case NotificationPriority.low:
        return Priority.low;
    }
  }

  Color _getPriorityColor(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.critical:
        return Colors.red;
      case NotificationPriority.high:
        return Colors.orange;
      case NotificationPriority.medium:
        return Colors.blue;
      case NotificationPriority.low:
        return Colors.grey;
    }
  }

  void dispose() {
    _notificationStream.close();
  }
}
