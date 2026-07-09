/// Status de ciclo da fatura do cartao de credito.
enum CreditCardInvoiceStatus { aberta, fechada, paga }

extension CreditCardInvoiceStatusX on CreditCardInvoiceStatus {
  String get dbValue {
    switch (this) {
      case CreditCardInvoiceStatus.aberta:
        return 'aberta';
      case CreditCardInvoiceStatus.fechada:
        return 'fechada';
      case CreditCardInvoiceStatus.paga:
        return 'paga';
    }
  }
}

CreditCardInvoiceStatus invoiceStatusFromDb(String? value) {
  switch ((value ?? '').trim().toLowerCase()) {
    case 'fechada':
      return CreditCardInvoiceStatus.fechada;
    case 'paga':
      return CreditCardInvoiceStatus.paga;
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
    this.status = CreditCardInvoiceStatus.aberta,
    this.dataPagamento,
    this.contaOrigemPagamento,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cartaoId': cartaoId,
      'competencia': competencia,
      'fechamento': fechamento,
      'vencimento': vencimento,
      'valorTotal': valorTotal,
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
      status: status ?? this.status,
      dataPagamento: dataPagamento ?? this.dataPagamento,
      contaOrigemPagamento: contaOrigemPagamento ?? this.contaOrigemPagamento,
    );
  }
}
