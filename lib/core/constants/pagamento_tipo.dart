/// Tipos de pagamento aceitos em todo o aplicativo.
enum PagamentoTipo {
  dinheiro,
  pix,
  debito,
  credito,
  cartaoAlimentacao,
}

/// Extensoes utilitarias para serializacao e exibicao de [PagamentoTipo].
extension PagamentoTipoX on PagamentoTipo {
  String get dbValue {
    switch (this) {
      case PagamentoTipo.dinheiro:
        return 'dinheiro';
      case PagamentoTipo.pix:
        return 'pix';
      case PagamentoTipo.debito:
        return 'debito';
      case PagamentoTipo.credito:
        return 'credito';
      case PagamentoTipo.cartaoAlimentacao:
        return 'cartaoAlimentacao';
    }
  }

  String get label {
    switch (this) {
      case PagamentoTipo.dinheiro:
        return 'Dinheiro';
      case PagamentoTipo.pix:
        return 'Pix';
      case PagamentoTipo.debito:
        return 'Debito';
      case PagamentoTipo.credito:
        return 'Credito';
      case PagamentoTipo.cartaoAlimentacao:
        return 'Cartao Alimentacao';
    }
  }
}

PagamentoTipo pagamentoTipoFromDb(String? value) {
  final normalized = (value ?? '').trim().toLowerCase();
  switch (normalized) {
    case 'dinheiro':
      return PagamentoTipo.dinheiro;
    case 'pix':
      return PagamentoTipo.pix;
    case 'debito':
    case 'débito':
      return PagamentoTipo.debito;
    case 'credito':
    case 'crédito':
      return PagamentoTipo.credito;
    case 'cartaoalimentacao':
    case 'cartao_alimentacao':
    case 'cartao-alimentacao':
    case 'cartao alimentacao':
    case 'cartaoalimentação':
      return PagamentoTipo.cartaoAlimentacao;
    default:
      return PagamentoTipo.pix;
  }
}
