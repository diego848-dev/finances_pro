import 'package:finances_pro/core/constants/pagamento_tipo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pagamento tipo parser', () {
    expect(pagamentoTipoFromDb('credito'), PagamentoTipo.credito);
    expect(
      pagamentoTipoFromDb('cartao alimentacao'),
      PagamentoTipo.cartaoAlimentacao,
    );
  });
}
