/// Resultado estruturado do escaneamento de uma nota fiscal.
class ReceiptScanResult {
  final String? estabelecimento;
  final double? valor;
  final DateTime? data;
  final String? numeroNota;
  final String? descricao;
  final int? categoriaIdSugerida;
  final String? categoriaNomeSugerida;
  final String textoBruto;
  final double confiancaGeral;
  final Map<String, double> confiancaPorCampo;

  const ReceiptScanResult({
    this.estabelecimento,
    this.valor,
    this.data,
    this.numeroNota,
    this.descricao,
    this.categoriaIdSugerida,
    this.categoriaNomeSugerida,
    required this.textoBruto,
    this.confiancaGeral = 0,
    this.confiancaPorCampo = const {},
  });

  bool get temTexto => textoBruto.trim().isNotEmpty;

  bool get temValorIdentificado => valor != null && valor! > 0;

  bool get temEstabelecimento =>
      estabelecimento != null && estabelecimento!.trim().isNotEmpty;

  ReceiptScanResult copyWith({
    String? estabelecimento,
    double? valor,
    DateTime? data,
    String? numeroNota,
    String? descricao,
    int? categoriaIdSugerida,
    String? categoriaNomeSugerida,
    String? textoBruto,
    double? confiancaGeral,
    Map<String, double>? confiancaPorCampo,
  }) {
    return ReceiptScanResult(
      estabelecimento: estabelecimento ?? this.estabelecimento,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      numeroNota: numeroNota ?? this.numeroNota,
      descricao: descricao ?? this.descricao,
      categoriaIdSugerida: categoriaIdSugerida ?? this.categoriaIdSugerida,
      categoriaNomeSugerida:
          categoriaNomeSugerida ?? this.categoriaNomeSugerida,
      textoBruto: textoBruto ?? this.textoBruto,
      confiancaGeral: confiancaGeral ?? this.confiancaGeral,
      confiancaPorCampo: confiancaPorCampo ?? this.confiancaPorCampo,
    );
  }
}
