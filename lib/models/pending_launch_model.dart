enum PendingLaunchSourceType { recurring, installment }

enum PendingLaunchStatus { queued, deferred }

class PendingLaunchModel {
  final int? id;
  final PendingLaunchSourceType sourceType;
  final PendingLaunchStatus status;
  final int sourceId;
  final String description;
  final double amount;
  final String transactionDate;
  final int categoryId;
  final String transactionType;
  final String paymentMethod;
  final int? creditCardId;
  final int? foodCardId;
  final int? installmentNumber;
  final int? installmentTotal;
  final DateTime createdAt;
  final DateTime? deferredAt;
  final DateTime? remindAt;

  const PendingLaunchModel({
    this.id,
    required this.sourceType,
    required this.status,
    required this.sourceId,
    required this.description,
    required this.amount,
    required this.transactionDate,
    required this.categoryId,
    required this.transactionType,
    required this.paymentMethod,
    this.creditCardId,
    this.foodCardId,
    this.installmentNumber,
    this.installmentTotal,
    required this.createdAt,
    this.deferredAt,
    this.remindAt,
  });

  bool get isRevenue => transactionType == 'Receita';

  String get typeLabel => isRevenue ? 'Receita' : 'Despesa';

  String get sourceLabel {
    switch (sourceType) {
      case PendingLaunchSourceType.recurring:
        return 'Recorrência';
      case PendingLaunchSourceType.installment:
        return 'Parcelamento';
    }
  }

  String get displayName {
    if (installmentNumber != null && installmentTotal != null) {
      return '$description (${installmentNumber!}/${installmentTotal!})';
    }
    return description;
  }

  PendingLaunchModel copyWith({
    int? id,
    PendingLaunchSourceType? sourceType,
    PendingLaunchStatus? status,
    int? sourceId,
    String? description,
    double? amount,
    String? transactionDate,
    int? categoryId,
    String? transactionType,
    String? paymentMethod,
    int? creditCardId,
    int? foodCardId,
    int? installmentNumber,
    int? installmentTotal,
    DateTime? createdAt,
    DateTime? deferredAt,
    DateTime? remindAt,
  }) {
    return PendingLaunchModel(
      id: id ?? this.id,
      sourceType: sourceType ?? this.sourceType,
      status: status ?? this.status,
      sourceId: sourceId ?? this.sourceId,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      transactionDate: transactionDate ?? this.transactionDate,
      categoryId: categoryId ?? this.categoryId,
      transactionType: transactionType ?? this.transactionType,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      creditCardId: creditCardId ?? this.creditCardId,
      foodCardId: foodCardId ?? this.foodCardId,
      installmentNumber: installmentNumber ?? this.installmentNumber,
      installmentTotal: installmentTotal ?? this.installmentTotal,
      createdAt: createdAt ?? this.createdAt,
      deferredAt: deferredAt ?? this.deferredAt,
      remindAt: remindAt ?? this.remindAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sourceType': sourceType.name,
      'status': status.name,
      'sourceId': sourceId,
      'description': description,
      'amount': amount,
      'transactionDate': transactionDate,
      'categoryId': categoryId,
      'transactionType': transactionType,
      'paymentMethod': paymentMethod,
      'creditCardId': creditCardId,
      'foodCardId': foodCardId,
      'installmentNumber': installmentNumber,
      'installmentTotal': installmentTotal,
      'createdAt': createdAt.toIso8601String(),
      'deferredAt': deferredAt?.toIso8601String(),
      'remindAt': remindAt?.toIso8601String(),
    };
  }

  factory PendingLaunchModel.fromMap(Map<String, dynamic> map) {
    return PendingLaunchModel(
      id: map['id'] as int?,
      sourceType: PendingLaunchSourceType.values.firstWhere(
        (value) => value.name == map['sourceType'],
      ),
      status: PendingLaunchStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => PendingLaunchStatus.queued,
      ),
      sourceId: map['sourceId'] as int,
      description: map['description'] as String,
      amount: (map['amount'] as num).toDouble(),
      transactionDate: map['transactionDate'] as String,
      categoryId: map['categoryId'] as int,
      transactionType: map['transactionType'] as String,
      paymentMethod: (map['paymentMethod'] as String?) ?? 'pix',
      creditCardId: map['creditCardId'] as int?,
      foodCardId: map['foodCardId'] as int?,
      installmentNumber: map['installmentNumber'] as int?,
      installmentTotal: map['installmentTotal'] as int?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      deferredAt: (map['deferredAt'] as String?) != null
          ? DateTime.tryParse(map['deferredAt'] as String)
          : null,
      remindAt: (map['remindAt'] as String?) != null
          ? DateTime.tryParse(map['remindAt'] as String)
          : null,
    );
  }
}
