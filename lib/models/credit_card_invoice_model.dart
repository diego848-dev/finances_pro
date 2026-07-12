/// Status de ciclo da fatura do cartao de credito.
enum CreditCardInvoiceStatus {
  aberta,
  fechada,
  parcialmentePaga,
  paga,
  vencida,
  rolada,
  parcelada,
}

extension CreditCardInvoiceStatusX on CreditCardInvoiceStatus {
  String get dbValue {
    switch (this) {
      case CreditCardInvoiceStatus.aberta:
        return 'aberta';
      case CreditCardInvoiceStatus.fechada:
        return 'fechada';
      case CreditCardInvoiceStatus.parcialmentePaga:
        return 'parcialmente_paga';
      case CreditCardInvoiceStatus.paga:
        return 'paga';
      case CreditCardInvoiceStatus.vencida:
        return 'vencida';
      case CreditCardInvoiceStatus.rolada:
        return 'rolada';
      case CreditCardInvoiceStatus.parcelada:
        return 'parcelada';
    }
  }

  String get label {
    switch (this) {
      case CreditCardInvoiceStatus.aberta:
        return 'Aberta';
      case CreditCardInvoiceStatus.fechada:
        return 'Fechada';
      case CreditCardInvoiceStatus.parcialmentePaga:
        return 'Parcialmente paga';
      case CreditCardInvoiceStatus.paga:
        return 'Paga';
      case CreditCardInvoiceStatus.vencida:
        return 'Vencida';
      case CreditCardInvoiceStatus.rolada:
        return 'Rolada';
      case CreditCardInvoiceStatus.parcelada:
        return 'Parcelada';
    }
  }
}

CreditCardInvoiceStatus invoiceStatusFromDb(String? value) {
  switch ((value ?? '').trim().toLowerCase()) {
    case 'fechada':
      return CreditCardInvoiceStatus.fechada;
    case 'parcialmente_paga':
      return CreditCardInvoiceStatus.parcialmentePaga;
    case 'paga':
      return CreditCardInvoiceStatus.paga;
    case 'vencida':
      return CreditCardInvoiceStatus.vencida;
    case 'rolada':
      return CreditCardInvoiceStatus.rolada;
    case 'parcelada':
      return CreditCardInvoiceStatus.parcelada;
    case 'aberta':
    default:
      return CreditCardInvoiceStatus.aberta;
  }
}

/// Entidade que representa uma fatura mensal de cartao de credito.
class CreditCardInvoiceModel {
  final int? id;
  final int cartaoId;
  final String competencia;
  final String fechamento;
  final String vencimento;
  final double valorTotal;
  final double valorPago;
  final double valorRolado;
  final CreditCardInvoiceStatus status;
  final String? dataPagamento;
  final String? contaOrigemPagamento;

  const CreditCardInvoiceModel({
    this.id,
    required this.cartaoId,
    required this.competencia,
    required this.fechamento,
    required this.vencimento,
    required this.valorTotal,
    this.valorPago = 0,
    this.valorRolado = 0,
    this.status = CreditCardInvoiceStatus.aberta,
    this.dataPagamento,
    this.contaOrigemPagamento,
  });

  /// Saldo ainda devido nesta fatura (antes de rollover/parcelamento).
  double get saldoDevedor {
    final saldo = valorTotal - valorPago - valorRolado;
    return saldo < 0.009 ? 0 : saldo;
  }

  bool get podePagar =>
      saldoDevedor > 0 &&
      status != CreditCardInvoiceStatus.paga &&
      status != CreditCardInvoiceStatus.rolada &&
      status != CreditCardInvoiceStatus.parcelada;

  bool get estaVencida {
    if (!podePagar) return false;
    final parsed = DateTime.tryParse(vencimento);
    if (parsed == null) return false;
    final hoje = DateTime.now();
    final vencimentoDate = DateTime(parsed.year, parsed.month, parsed.day);
    final hojeDate = DateTime(hoje.year, hoje.month, hoje.day);
    return vencimentoDate.isBefore(hojeDate);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cartaoId': cartaoId,
      'competencia': competencia,
      'fechamento': fechamento,
      'vencimento': vencimento,
      'valorTotal': valorTotal,
      'valorPago': valorPago,
      'valorRolado': valorRolado,
      'status': status.dbValue,
      'dataPagamento': dataPagamento,
      'contaOrigemPagamento': contaOrigemPagamento,
    };
  }

  factory CreditCardInvoiceModel.fromMap(Map<String, dynamic> map) {
    return CreditCardInvoiceModel(
      id: map['id'] as int?,
      cartaoId: map['cartaoId'] as int,
      competencia: map['competencia'] as String,
      fechamento: map['fechamento'] as String,
      vencimento: map['vencimento'] as String,
      valorTotal: (map['valorTotal'] as num?)?.toDouble() ?? 0,
      valorPago: (map['valorPago'] as num?)?.toDouble() ?? 0,
      valorRolado: (map['valorRolado'] as num?)?.toDouble() ?? 0,
      status: invoiceStatusFromDb(map['status'] as String?),
      dataPagamento: map['dataPagamento'] as String?,
      contaOrigemPagamento: map['contaOrigemPagamento'] as String?,
    );
  }

  CreditCardInvoiceModel copyWith({
    int? id,
    int? cartaoId,
    String? competencia,
    String? fechamento,
    String? vencimento,
    double? valorTotal,
    double? valorPago,
    double? valorRolado,
    CreditCardInvoiceStatus? status,
    String? dataPagamento,
    String? contaOrigemPagamento,
  }) {
    return CreditCardInvoiceModel(
      id: id ?? this.id,
      cartaoId: cartaoId ?? this.cartaoId,
      competencia: competencia ?? this.competencia,
      fechamento: fechamento ?? this.fechamento,
      vencimento: vencimento ?? this.vencimento,
      valorTotal: valorTotal ?? this.valorTotal,
      valorPago: valorPago ?? this.valorPago,
      valorRolado: valorRolado ?? this.valorRolado,
      status: status ?? this.status,
      dataPagamento: dataPagamento ?? this.dataPagamento,
      contaOrigemPagamento: contaOrigemPagamento ?? this.contaOrigemPagamento,
    );
  }
}
