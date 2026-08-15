import 'package:flutter/material.dart';

enum NotificationType {
  billDueTomorrow,
  billDueToday,
  billOverdue,
  creditCardClosesToday,
  creditCardDueTomorrow,
  creditCardLimitWarning,
  creditCardLimitExceeded,
  creditCardPaymentConfirmed,
  creditCardBestDayToBuy,
  lowBalance,
  balanceNegative,
  balancePositive,
  salaryExpected,
  recurringRevenue,
  recurringExpense,
  dailySummary,
}

enum NotificationPriority { low, medium, high, critical }

class NotificationModel {
  final int? id;
  final NotificationType type;
  final String title;
  final String body;
  final NotificationPriority priority;
  final DateTime createdAt;
  final DateTime? scheduledFor;
  final bool isRead;
  final bool isScheduled;
  final int? relatedId;
  final String? relatedType;

  const NotificationModel({
    this.id,
    required this.type,
    required this.title,
    required this.body,
    this.priority = NotificationPriority.medium,
    required this.createdAt,
    this.scheduledFor,
    this.isRead = false,
    this.isScheduled = false,
    this.relatedId,
    this.relatedType,
  });

  Color get color {
    switch (type) {
      case NotificationType.billDueTomorrow:
      case NotificationType.billDueToday:
      case NotificationType.billOverdue:
        return Colors.orange;
      case NotificationType.creditCardClosesToday:
      case NotificationType.creditCardDueTomorrow:
      case NotificationType.creditCardLimitWarning:
      case NotificationType.creditCardLimitExceeded:
      case NotificationType.creditCardPaymentConfirmed:
      case NotificationType.creditCardBestDayToBuy:
        return Colors.purple;
      case NotificationType.lowBalance:
      case NotificationType.balanceNegative:
        return Colors.red;
      case NotificationType.balancePositive:
      case NotificationType.salaryExpected:
      case NotificationType.recurringRevenue:
        return Colors.green;
      case NotificationType.recurringExpense:
        return Colors.blueGrey;
      case NotificationType.dailySummary:
        return Colors.blue;
    }
  }

  IconData get icon {
    switch (type) {
      case NotificationType.billDueTomorrow:
      case NotificationType.billDueToday:
        return Icons.receipt_long_rounded;
      case NotificationType.billOverdue:
        return Icons.warning_amber_rounded;
      case NotificationType.creditCardClosesToday:
      case NotificationType.creditCardDueTomorrow:
        return Icons.credit_card_rounded;
      case NotificationType.creditCardLimitWarning:
      case NotificationType.creditCardLimitExceeded:
        return Icons.credit_score_rounded;
      case NotificationType.creditCardPaymentConfirmed:
        return Icons.check_circle_rounded;
      case NotificationType.creditCardBestDayToBuy:
        return Icons.shopping_cart_rounded;
      case NotificationType.lowBalance:
      case NotificationType.balanceNegative:
        return Icons.trending_down_rounded;
      case NotificationType.balancePositive:
      case NotificationType.salaryExpected:
        return Icons.trending_up_rounded;
      case NotificationType.recurringRevenue:
        return Icons.arrow_upward_rounded;
      case NotificationType.recurringExpense:
        return Icons.arrow_downward_rounded;
      case NotificationType.dailySummary:
        return Icons.summarize_rounded;
    }
  }

  String get typeLabel {
    switch (type) {
      case NotificationType.billDueTomorrow:
        return 'Conta a Vencer';
      case NotificationType.billDueToday:
        return 'Vencimento Hoje';
      case NotificationType.billOverdue:
        return 'Conta Atrasada';
      case NotificationType.creditCardClosesToday:
        return 'Fatura Fecha Hoje';
      case NotificationType.creditCardDueTomorrow:
        return 'Fatura Vence Amanhã';
      case NotificationType.creditCardLimitWarning:
        return 'Limite do Cartão';
      case NotificationType.creditCardLimitExceeded:
        return 'Limite Excedido';
      case NotificationType.creditCardPaymentConfirmed:
        return 'Pagamento Confirmado';
      case NotificationType.creditCardBestDayToBuy:
        return 'Melhor Dia para Compras';
      case NotificationType.lowBalance:
        return 'Saldo Baixo';
      case NotificationType.balanceNegative:
        return 'Saldo Negativo';
      case NotificationType.balancePositive:
        return 'Saldo Positivo';
      case NotificationType.salaryExpected:
        return 'Salário Previsto';
      case NotificationType.recurringRevenue:
        return 'Receita Pendente';
      case NotificationType.recurringExpense:
        return 'Despesa Pendente';
      case NotificationType.dailySummary:
        return 'Resumo do Dia';
    }
  }

  NotificationModel copyWith({
    int? id,
    NotificationType? type,
    String? title,
    String? body,
    NotificationPriority? priority,
    DateTime? createdAt,
    DateTime? scheduledFor,
    bool? isRead,
    bool? isScheduled,
    int? relatedId,
    String? relatedType,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      priority: priority ?? this.priority,
      createdAt: createdAt ?? this.createdAt,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      isRead: isRead ?? this.isRead,
      isScheduled: isScheduled ?? this.isScheduled,
      relatedId: relatedId ?? this.relatedId,
      relatedType: relatedType ?? this.relatedType,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'body': body,
      'priority': priority.name,
      'createdAt': createdAt.toIso8601String(),
      'scheduledFor': scheduledFor?.toIso8601String(),
      'isRead': isRead ? 1 : 0,
      'isScheduled': isScheduled ? 1 : 0,
      'relatedId': relatedId,
      'relatedType': relatedType,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] as int?,
      type: NotificationType.values.firstWhere((e) => e.name == map['type']),
      title: map['title'] as String,
      body: map['body'] as String,
      priority: NotificationPriority.values.firstWhere(
        (e) => e.name == map['priority'],
        orElse: () => NotificationPriority.medium,
      ),
      createdAt: DateTime.parse(map['createdAt'] as String),
      scheduledFor: map['scheduledFor'] != null
          ? DateTime.parse(map['scheduledFor'] as String)
          : null,
      isRead: (map['isRead'] as int) == 1,
      isScheduled: (map['isScheduled'] as int) == 1,
      relatedId: map['relatedId'] as int?,
      relatedType: map['relatedType'] as String?,
    );
  }

  @override
  String toString() {
    return 'NotificationModel(id: $id, type: $type, title: $title, isRead: $isRead)';
  }
}
