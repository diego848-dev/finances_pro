import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/notification_model.dart';
import 'notification_service.dart';

class NotificationScheduler {
  final NotificationService _notificationService = NotificationService();
  Timer? _dailySummaryTimer;
  Timer? _balanceCheckTimer;

  bool _balanceNotificationsEnabled = true;
  bool _billNotificationsEnabled = true;
  bool _creditCardNotificationsEnabled = true;
  bool _dailySummaryEnabled = true;
  double _minimumBalance = 100.0;
  TimeOfDay _dailySummaryTime = const TimeOfDay(hour: 20, minute: 0);
  TimeOfDay _quietHoursStart = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _quietHoursEnd = const TimeOfDay(hour: 7, minute: 0);

  int _notificationIdCounter = DateTime.now().millisecondsSinceEpoch;

  int get _nextId => ++_notificationIdCounter;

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
    _balanceNotificationsEnabled =
        balanceNotifications ?? _balanceNotificationsEnabled;
    _billNotificationsEnabled = billNotifications ?? _billNotificationsEnabled;
    _creditCardNotificationsEnabled =
        creditCardNotifications ?? _creditCardNotificationsEnabled;
    _dailySummaryEnabled = dailySummary ?? _dailySummaryEnabled;
    _minimumBalance = minimumBalance ?? _minimumBalance;
    _dailySummaryTime = dailySummaryTime ?? _dailySummaryTime;
    _quietHoursStart = quietHoursStart ?? _quietHoursStart;
    _quietHoursEnd = quietHoursEnd ?? _quietHoursEnd;
    _scheduleDailySummary();
  }

  void startScheduler() {
    _scheduleDailySummary();
    _startBalanceChecker();
  }

  void stopScheduler() {
    _dailySummaryTimer?.cancel();
    _balanceCheckTimer?.cancel();
  }

  // ==================== CONTAS A VENCER ====================

  void scheduleBillNotifications(List<Map<String, dynamic>> bills) {
    if (!_billNotificationsEnabled) return;

    for (final bill in bills) {
      final dueDate = bill['dueDate'] as DateTime;
      final description = bill['description'] as String;
      final amount = bill['amount'] as double;
      final billId = bill['id'] as int;

      _notificationService.cancelPendingNotificationsByType('bill_$billId');

      final oneDayBefore = dueDate.subtract(const Duration(days: 1));
      if (_isInFuture(oneDayBefore)) {
        _scheduleNotification(
          type: NotificationType.billDueTomorrow,
          title: '⚠️ Conta a Vencer Amanhã',
          body: '$description vence amanhã (${_formatCurrency(amount)})',
          priority: NotificationPriority.high,
          scheduledDate: _getMorningTime(oneDayBefore),
          relatedId: billId,
          relatedType: 'bill_$billId',
        );
      }

      if (_isInFuture(dueDate) || _isToday(dueDate)) {
        _scheduleNotification(
          type: NotificationType.billDueToday,
          title: '📅 Conta Vence Hoje',
          body: 'Hoje vence $description (${_formatCurrency(amount)})',
          priority: NotificationPriority.high,
          scheduledDate: _getMorningTime(dueDate),
          relatedId: billId,
          relatedType: 'bill_$billId',
        );
      }

      final overdueDate = dueDate.add(const Duration(days: 1));
      if (_isToday(overdueDate) || _isInFuture(overdueDate)) {
        _scheduleNotification(
          type: NotificationType.billOverdue,
          title: '🚨 Conta Atrasada',
          body: '$description está atrasada! (${_formatCurrency(amount)})',
          priority: NotificationPriority.critical,
          scheduledDate: _getMorningTime(overdueDate),
          relatedId: billId,
          relatedType: 'bill_$billId',
        );
      }
    }
  }

  void cancelBillNotifications(int billId) {
    _notificationService.cancelPendingNotificationsByType('bill_$billId');
  }

  // ==================== CARTÃO DE CRÉDITO ====================

  void scheduleCreditCardNotifications(Map<String, dynamic> card) {
    if (!_creditCardNotificationsEnabled) return;

    final cardId = card['id'] as int;
    final cardName = card['name'] as String;
    final closingDay = card['closingDay'] as int;
    final dueDay = card['dueDay'] as int;
    final currentLimit = card['limit'] as double;
    final usedAmount = card['usedAmount'] as double;

    final closesDate = _getNextDate(closingDay);
    if (_isToday(closesDate)) {
      _sendImmediateNotification(
        type: NotificationType.creditCardClosesToday,
        title: '💳 Fatura Fecha Hoje',
        body: 'A fatura do $cardName fecha hoje. Confira seus gastos!',
        priority: NotificationPriority.medium,
        relatedId: cardId,
        relatedType: 'card_$cardId',
      );
    }

    final dueDate = _getNextDate(dueDay);
    final oneDayBefore = dueDate.subtract(const Duration(days: 1));
    if (_isToday(oneDayBefore)) {
      _sendImmediateNotification(
        type: NotificationType.creditCardDueTomorrow,
        title: '💳 Fatura Vence Amanhã',
        body: 'A fatura do $cardName vence amanhã. Não esqueça!',
        priority: NotificationPriority.high,
        relatedId: cardId,
        relatedType: 'card_$cardId',
      );
    }

    final usagePercent = (usedAmount / currentLimit) * 100;
    if (usagePercent >= 80 && usagePercent < 100) {
      _sendImmediateNotification(
        type: NotificationType.creditCardLimitWarning,
        title: '💳 Alerta de Limite',
        body:
            'Você utilizou ${usagePercent.toStringAsFixed(0)}% do limite do $cardName',
        priority: NotificationPriority.high,
        relatedId: cardId,
        relatedType: 'card_$cardId',
      );
    }

    if (usagePercent >= 100) {
      _sendImmediateNotification(
        type: NotificationType.creditCardLimitExceeded,
        title: '🚨 Limite Excedido',
        body: 'O limite do $cardName foi excedido! Cuidado com os juros.',
        priority: NotificationPriority.critical,
        relatedId: cardId,
        relatedType: 'card_$cardId',
      );
    }

    final bestDay = closesDate.add(const Duration(days: 1));
    if (_isToday(bestDay)) {
      _sendImmediateNotification(
        type: NotificationType.creditCardBestDayToBuy,
        title: '🛍️ Melhor Dia para Compras',
        body: 'Hoje é o melhor dia para comprar com o $cardName!',
        priority: NotificationPriority.low,
        relatedId: cardId,
        relatedType: 'card_$cardId',
      );
    }
  }

  // ==================== SALDO ====================

  void _startBalanceChecker() {
    _balanceCheckTimer?.cancel();
    _balanceCheckTimer = Timer.periodic(
      const Duration(hours: 6),
      (_) => checkBalance(),
    );
  }

  void checkBalance({
    double? currentBalance,
    bool? balanceWasNegative,
    double? expectedSalary,
    DateTime? salaryDate,
  }) {
    if (!_balanceNotificationsEnabled) return;

    if (currentBalance != null && currentBalance < 0) {
      _sendImmediateNotification(
        type: NotificationType.balanceNegative,
        title: '📉 Saldo Negativo',
        body: 'Seu saldo está negativo: ${_formatCurrency(currentBalance)}',
        priority: NotificationPriority.critical,
      );
    }

    if (currentBalance != null &&
        currentBalance < _minimumBalance &&
        currentBalance >= 0) {
      _sendImmediateNotification(
        type: NotificationType.lowBalance,
        title: '⚠️ Saldo Baixo',
        body: 'Seu saldo ficou abaixo de ${_formatCurrency(_minimumBalance)}',
        priority: NotificationPriority.high,
      );
    }

    if (balanceWasNegative == true &&
        currentBalance != null &&
        currentBalance >= 0) {
      _sendImmediateNotification(
        type: NotificationType.balancePositive,
        title: '📈 Saldo Positivo',
        body: 'Seu saldo voltou a ficar positivo! Continue assim.',
        priority: NotificationPriority.medium,
      );
    }

    if (expectedSalary != null &&
        salaryDate != null &&
        _isToday(salaryDate.subtract(const Duration(days: 1)))) {
      _sendImmediateNotification(
        type: NotificationType.salaryExpected,
        title: '💰 Salário Previsto',
        body:
            'Amanhã está prevista a entrada do seu salário (${_formatCurrency(expectedSalary)})',
        priority: NotificationPriority.medium,
      );
    }
  }

  // ==================== LANÇAMENTOS RECORRENTES ====================

  void notifyRecurringTransaction({
    required bool isRevenue,
    required String description,
    required double amount,
    required double newBalance,
  }) {
    debugPrint('ℹ️ Aviso de recorrência pendente: $description');

    final emoji = isRevenue ? '💰' : '🧾';

    _sendImmediateNotification(
      type: isRevenue
          ? NotificationType.recurringRevenue
          : NotificationType.recurringExpense,
      title: '$emoji ${isRevenue ? "Receita" : "Despesa"} Pendente',
      body:
          '$description de ${_formatCurrency(amount)} está pendente e aguarda confirmação manual.',
      priority: NotificationPriority.high,
    );
  }

  // ==================== RESUMO DIÁRIO ====================

  void _scheduleDailySummary() {
    _dailySummaryTimer?.cancel();
    if (!_dailySummaryEnabled) return;

    final now = DateTime.now();
    var scheduledTime = DateTime(
      now.year,
      now.month,
      now.day,
      _dailySummaryTime.hour,
      _dailySummaryTime.minute,
    );
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }
    _dailySummaryTimer = Timer(scheduledTime.difference(now), () {
      _scheduleDailySummary();
    });
  }

  void sendDailySummary({
    required double totalRevenue,
    required double totalExpenses,
    required double dayBalance,
    required String biggestExpense,
    required double biggestExpenseAmount,
  }) {
    if (!_dailySummaryEnabled) return;
    _sendImmediateNotification(
      type: NotificationType.dailySummary,
      title: '📊 Resumo de Hoje',
      body:
          'Receitas: ${_formatCurrency(totalRevenue)}\n'
          'Despesas: ${_formatCurrency(totalExpenses)}\n'
          'Saldo do dia: ${_formatCurrency(dayBalance)}\n'
          'Maior gasto: $biggestExpense — ${_formatCurrency(biggestExpenseAmount)}',
      priority: NotificationPriority.low,
    );
  }

  // ==================== MÉTODOS AUXILIARES ====================

  void _scheduleNotification({
    required NotificationType type,
    required String title,
    required String body,
    required NotificationPriority priority,
    required DateTime scheduledDate,
    int? relatedId,
    String? relatedType,
  }) {
    debugPrint('📅 Agendando: $title para $scheduledDate');

    final notification = NotificationModel(
      id: _nextId,
      type: type,
      title: title,
      body: body,
      priority: priority,
      createdAt: DateTime.now(),
      scheduledFor: scheduledDate,
      isScheduled: true,
      relatedId: relatedId,
      relatedType: relatedType,
    );

    _notificationService.addNotification(notification);
    _notificationService.scheduleNotification(
      id: notification.id!,
      title: notification.title,
      body: notification.body,
      scheduledDate: scheduledDate,
      priority: notification.priority,
    );
  }

  void _sendImmediateNotification({
    required NotificationType type,
    required String title,
    required String body,
    required NotificationPriority priority,
    int? relatedId,
    String? relatedType,
  }) {
    debugPrint('📢 ENVIANDO NOTIFICAÇÃO: $title');
    debugPrint('   Body: $body');

    final notification = NotificationModel(
      id: _nextId,
      type: type,
      title: title,
      body: body,
      priority: priority,
      createdAt: DateTime.now(),
      isRead: false,
      isScheduled: false,
      relatedId: relatedId,
      relatedType: relatedType,
    );

    _notificationService.addNotification(notification);
    _notificationService.showNotification(
      id: notification.id!,
      title: notification.title,
      body: notification.body,
      priority: notification.priority,
    );

    debugPrint('✅ Notificação enviada! ID: ${notification.id}');
  }

  DateTime _getMorningTime(DateTime date) {
    return DateTime(date.year, date.month, date.day, 9, 0);
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isInFuture(DateTime date) {
    return date.isAfter(DateTime.now());
  }

  DateTime _getNextDate(int day) {
    final now = DateTime.now();
    var nextDate = DateTime(now.year, now.month, day);
    if (nextDate.isBefore(now) || nextDate == now) {
      nextDate = DateTime(now.year, now.month + 1, day);
    }
    return nextDate;
  }

  String _formatCurrency(double value) {
    if (value == 0) return 'R\$ 0,00';
    final isNegative = value < 0;
    final absValue = value.abs();
    final parts = absValue.toStringAsFixed(2).split('.');
    final formattedInteger = _addThousandSeparator(parts[0]);
    return '${isNegative ? '-' : ''}R\$ $formattedInteger,${parts[1]}';
  }

  String _addThousandSeparator(String number) {
    final buffer = StringBuffer();
    final length = number.length;
    for (int i = 0; i < length; i++) {
      if (i > 0 && (length - i) % 3 == 0) buffer.write('.');
      buffer.write(number[i]);
    }
    return buffer.toString();
  }

  void dispose() {
    stopScheduler();
  }
}
