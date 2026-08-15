import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../core/services/notification_service.dart';
import '../core/services/notification_scheduler.dart';

class NotificationViewModel extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final NotificationScheduler _scheduler = NotificationScheduler();

  StreamSubscription<NotificationModel>? _subscription;

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;

  // Configurações
  bool _balanceNotificationsEnabled = true;
  bool _billNotificationsEnabled = true;
  bool _creditCardNotificationsEnabled = true;
  bool _dailySummaryEnabled = true;
  double _minimumBalance = 100.0;
  TimeOfDay _dailySummaryTime = const TimeOfDay(hour: 20, minute: 0);
  TimeOfDay _quietHoursStart = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _quietHoursEnd = const TimeOfDay(hour: 7, minute: 0);

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get hasUnread => _unreadCount > 0;

  bool get balanceNotificationsEnabled => _balanceNotificationsEnabled;
  bool get billNotificationsEnabled => _billNotificationsEnabled;
  bool get creditCardNotificationsEnabled => _creditCardNotificationsEnabled;
  bool get dailySummaryEnabled => _dailySummaryEnabled;
  double get minimumBalance => _minimumBalance;
  TimeOfDay get dailySummaryTime => _dailySummaryTime;
  TimeOfDay get quietHoursStart => _quietHoursStart;
  TimeOfDay get quietHoursEnd => _quietHoursEnd;

  void initialize() {
    _notificationService.onNotificationTap = _onNotificationTapped;
    
    _subscription = _notificationService.notificationStream.listen((notification) {
      _loadNotifications();
    });

    _loadNotifications();
    _scheduler.startScheduler();
  }

  void _loadNotifications() {
    _notifications = _notificationService.notifications;
    _unreadCount = _notificationService.unreadCount;
    notifyListeners();
  }

  void markAsRead(int id) {
    _notificationService.markAsRead(id);
    _loadNotifications();
  }

  void markAllAsRead() {
    _notificationService.markAllAsRead();
    _loadNotifications();
  }

  void deleteNotification(int id) {
    _notificationService.deleteNotification(id);
    _loadNotifications();
  }

  void clearAll() {
    _notificationService.clearAll();
    _loadNotifications();
  }

  void updateSettings({
    bool? balanceNotifications,
    bool? billNotifications,
    bool? creditCardNotifications,
    bool? dailySummary,
    double? minimumBalance,
    TimeOfDay? dailySummaryTime,
    TimeOfDay? quietHoursStart,
    TimeOfDay? quietHoursEnd,
  }) {
    _balanceNotificationsEnabled = balanceNotifications ?? _balanceNotificationsEnabled;
    _billNotificationsEnabled = billNotifications ?? _billNotificationsEnabled;
    _creditCardNotificationsEnabled = creditCardNotifications ?? _creditCardNotificationsEnabled;
    _dailySummaryEnabled = dailySummary ?? _dailySummaryEnabled;
    _minimumBalance = minimumBalance ?? _minimumBalance;
    _dailySummaryTime = dailySummaryTime ?? _dailySummaryTime;
    _quietHoursStart = quietHoursStart ?? _quietHoursStart;
    _quietHoursEnd = quietHoursEnd ?? _quietHoursEnd;

    _scheduler.updateSettings(
      balanceNotifications: _balanceNotificationsEnabled,
      billNotifications: _billNotificationsEnabled,
      creditCardNotifications: _creditCardNotificationsEnabled,
      dailySummary: _dailySummaryEnabled,
      minimumBalance: _minimumBalance,
      dailySummaryTime: _dailySummaryTime,
      quietHoursStart: _quietHoursStart,
      quietHoursEnd: _quietHoursEnd,
    );

    notifyListeners();
  }

  void scheduleBillNotifications(List<Map<String, dynamic>> bills) {
    _scheduler.scheduleBillNotifications(bills);
  }

  void cancelBillNotifications(int billId) {
    _scheduler.cancelBillNotifications(billId);
  }

  void scheduleCreditCardNotifications(Map<String, dynamic> card) {
    _scheduler.scheduleCreditCardNotifications(card);
  }

  void checkBalance({
    double? currentBalance,
    bool? balanceWasNegative,
    double? expectedSalary,
    DateTime? salaryDate,
  }) {
    _scheduler.checkBalance(
      currentBalance: currentBalance,
      balanceWasNegative: balanceWasNegative,
      expectedSalary: expectedSalary,
      salaryDate: salaryDate,
    );
  }

  void notifyRecurringTransaction({
    required bool isRevenue,
    required String description,
    required double amount,
    required double newBalance,
  }) {
    _scheduler.notifyRecurringTransaction(
      isRevenue: isRevenue,
      description: description,
      amount: amount,
      newBalance: newBalance,
    );
  }

  void sendDailySummary({
    required double totalRevenue,
    required double totalExpenses,
    required double dayBalance,
    required String biggestExpense,
    required double biggestExpenseAmount,
  }) {
    _scheduler.sendDailySummary(
      totalRevenue: totalRevenue,
      totalExpenses: totalExpenses,
      dayBalance: dayBalance,
      biggestExpense: biggestExpense,
      biggestExpenseAmount: biggestExpenseAmount,
    );
  }

  void _onNotificationTapped(NotificationModel notification) {
    markAsRead(notification.id!);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _scheduler.dispose();
    super.dispose();
  }
}