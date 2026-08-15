import '../../models/receipt_scan_result.dart';

/// Extrai dados estruturados a partir do texto OCR de uma nota fiscal.
class ReceiptParser {
  static const _totalKeywords = [
    'total a pagar',
    'valor total',
    'total geral',
    'total da compra',
    'total pago',
    'valor pago',
    'total',
    'vlr total',
    'vl total',
  ];

  static const _ignoreKeywords = [
    'subtotal',
    'desconto',
    'troco',
    'tributos',
    'imposto',
    'icms',
    'pis',
    'cofins',
    'qtd',
    'quant',
    'unit',
    'un ',
  ];

  ReceiptScanResult parse(String texto) {
    if (texto.trim().isEmpty) {
      return ReceiptScanResult(textoBruto: '');
    }

    final linhas = texto
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final estabelecimento = _extrairEstabelecimento(linhas);
    final valor = _extrairValorTotal(linhas);
    final data = _extrairData(linhas);
    final numeroNota = _extrairNumeroNota(linhas);
    final descricao = _montarDescricao(estabelecimento, numeroNota);

    final confianca = <String, double>{};
    if (estabelecimento != null) confianca['estabelecimento'] = 0.75;
    if (valor != null) confianca['valor'] = 0.85;
    if (data != null) confianca['data'] = 0.7;
    if (numeroNota != null) confianca['numeroNota'] = 0.6;
    if (descricao.isNotEmpty) confianca['descricao'] = 0.65;

    final confiancaGeral = confianca.isEmpty
        ? 0.0
        : confianca.values.reduce((a, b) => a + b) / confianca.length;

    return ReceiptScanResult(
      estabelecimento: estabelecimento,
      valor: valor,
      data: data,
      numeroNota: numeroNota,
      descricao: descricao,
      textoBruto: texto,
      confiancaGeral: confiancaGeral,
      confiancaPorCampo: confianca,
    );
  }

  String? _extrairEstabelecimento(List<String> linhas) {
    for (var i = 0; i < linhas.length && i < 8; i++) {
      final linha = linhas[i];
      if (_linhaIgnoravel(linha)) continue;
      if (_pareceEndereco(linha)) continue;
      if (_pareceCnpjOuDocumento(linha)) continue;
      if (linha.length < 3) continue;
      if (RegExp(r'^\d').hasMatch(linha)) continue;
      return _normalizarTexto(linha);
    }
    return null;
  }

  double? _extrairValorTotal(List<String> linhas) {
    final candidatos = <_ValorCandidato>[];

    for (var i = 0; i < linhas.length; i++) {
      final linha = linhas[i].toLowerCase();
      final prioridade = _prioridadeTotal(linha);

      if (prioridade == 0 && _linhaIgnoravel(linhas[i])) continue;

      final valores = _extrairValoresMonetarios(linhas[i]);
      for (final valor in valores) {
        if (valor <= 0 || valor > 999999) continue;
        candidatos.add(_ValorCandidato(valor: valor, prioridade: prioridade, indice: i));
      }
    }

    if (candidatos.isEmpty) return null;

    candidatos.sort((a, b) {
      if (a.prioridade != b.prioridade) {
        return b.prioridade.compareTo(a.prioridade);
      }
      if (a.valor != b.valor) {
        return b.valor.compareTo(a.valor);
      }
      return b.indice.compareTo(a.indice);
    });

    return candidatos.first.valor;
  }

  int _prioridadeTotal(String linha) {
    for (var i = 0; i < _totalKeywords.length; i++) {
      if (linha.contains(_totalKeywords[i])) {
        return _totalKeywords.length - i + 10;
      }
    }
    return 0;
  }

  List<double> _extrairValoresMonetarios(String linha) {
    final resultados = <double>[];
    final regex = RegExp(
      r'(?:R\$?\s*)?(\d{1,3}(?:\.\d{3})*,\d{2}|\d+,\d{2})',
      caseSensitive: false,
    );

    for (final match in regex.allMatches(linha)) {
      final bruto = match.group(1);
      if (bruto == null) continue;
      final normalizado = bruto.replaceAll('.', '').replaceAll(',', '.');
      final valor = double.tryParse(normalizado);
      if (valor != null) resultados.add(valor);
    }

    return resultados;
  }

  DateTime? _extrairData(List<String> linhas) {
    final regexData = RegExp(
      r'(\d{2})[/\-.](\d{2})[/\-.](\d{2,4})',
    );

    for (final linha in linhas) {
      final match = regexData.firstMatch(linha);
      if (match == null) continue;

      final dia = int.tryParse(match.group(1)!);
      final mes = int.tryParse(match.group(2)!);
      var ano = int.tryParse(match.group(3)!);
      if (dia == null || mes == null || ano == null) continue;

      if (ano < 100) ano += 2000;
      if (mes < 1 || mes > 12 || dia < 1 || dia > 31) continue;

      return DateTime(ano, mes, dia);
    }

    return null;
  }

  String? _extrairNumeroNota(List<String> linhas) {
    final patterns = [
      RegExp(r'(?:nf-?e?|nota|cupom|doc\.?)\s*[:#]?\s*(\d{1,12})', caseSensitive: false),
      RegExp(r'(?:n\.?\s*[:#]?\s*)(\d{1,12})', caseSensitive: false),
    ];

    for (final linha in linhas) {
      for (final pattern in patterns) {
        final match = pattern.firstMatch(linha);
        if (match != null) return match.group(1);
      }
    }

    return null;
  }

  String _montarDescricao(String? estabelecimento, String? numeroNota) {
    if (estabelecimento == null || estabelecimento.isEmpty) {
      return numeroNota != null ? 'Compra - NF $numeroNota' : '';
    }
    if (numeroNota != null) {
      return 'Compra em $estabelecimento (NF $numeroNota)';
    }
    return 'Compra em $estabelecimento';
  }

  bool _linhaIgnoravel(String linha) {
    final lower = linha.toLowerCase();
    return _ignoreKeywords.any(lower.contains);
  }

  bool _pareceEndereco(String linha) {
    final lower = linha.toLowerCase();
    return lower.contains('rua ') ||
        lower.contains('avenida') ||
        lower.contains('av.') ||
        lower.contains('cep') ||
        RegExp(r'\b\d{5}-?\d{3}\b').hasMatch(linha);
  }

  bool _pareceCnpjOuDocumento(String linha) {
    return RegExp(r'\d{2}\.\d{3}\.\d{3}/\d{4}-\d{2}').hasMatch(linha) ||
        RegExp(r'\d{3}\.\d{3}\.\d{3}-\d{2}').hasMatch(linha);
  }

  String _normalizarTexto(String valor) {
    return valor.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

class _ValorCandidato {
  final double valor;
  final int prioridade;
  final int indice;

  const _ValorCandidato({
    required this.valor,
    required this.prioridade,
    required this.indice,
  });
}
