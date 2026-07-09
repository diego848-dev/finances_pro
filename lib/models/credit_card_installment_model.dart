/// Status de cada parcela vinculada a uma compra no credito.
enum CreditCardInstallmentStatus { aberta, paga }

extension CreditCardInstallmentStatusX on CreditCardInstallmentStatus {
  String get dbValue {
    switch (this) {
      case CreditCardInstallmentStatus.aberta:
        return 'aberta';
      case CreditCardInstallmentStatus.paga:
        return 'paga';
    }
  }
}

CreditCardInstallmentStatus installmentStatusFromDb(String? value) {
  switch ((value ?? '').trim().toLowerCase()) {
    case 'paga':
      return CreditCardInstallmentStatus.paga;
    case 'aberta':
    default:
      return CreditCardInstallmentStatus.aberta;
  }
}

/// Entidade de parcela de compra no cartao de credito.
class CreditCardInstallmentModel {
  final int? id;
  final int cartaoId;
  final int invoiceId;
  final String descricaoCompra;
  final int numero;
  final int quantidade;
  final double valor;
  final String competencia;
  final CreditCardInstallmentStatus status;

  const CreditCardInstallmentModel({
    this.id,
    required this.cartaoId,
    required this.invoiceId,
    required this.descricaoCompra,
    required this.numero,
    required this.quantidade,
    required this.valor,
    required this.competencia,
    this.status = CreditCardInstallmentStatus.aberta,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cartaoId': cartaoId,
      'invoiceId': invoiceId,
      'descricaoCompra': descricaoCompra,
      'numero': numero,
      'quantidade': quantidade,
      'valor': valor,
      'competencia': competencia,
      'status': status.dbValue,
    };
  }

  factory CreditCardInstallmentModel.fromMap(Map<String, dynamic> map) {
    return CreditCardInstallmentModel(
      id: map['id'] as int?,
      cartaoId: map['cartaoId'] as int,
      invoiceId: map['invoiceId'] as int,
      descricaoCompra: map['descricaoCompra'] as String? ?? '',
      numero: (map['numero'] as int?) ?? 1,
      quantidade: (map['quantidade'] as int?) ?? 1,
      valor: (map['valor'] as num?)?.toDouble() ?? 0,
      competencia: map['competencia'] as String? ?? '',
      status: installmentStatusFromDb(map['status'] as String?),
    );
  }
}
