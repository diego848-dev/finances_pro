import '../../models/categoria_model.dart';

/// Classifica a categoria da despesa com base no nome do estabelecimento e texto OCR.
class ReceiptCategoryClassifier {
  static const _regras = <_RegraCategoria>[
    _RegraCategoria(
      categoria: 'Alimentação',
      termos: [
        'supermercado',
        'mercado',
        'hipermercado',
        'atacadao',
        'atacadão',
        'assai',
        'carrefour',
        'extra',
        'pao de acucar',
        'pão de açúcar',
        'restaurante',
        'lanchonete',
        'padaria',
        'açougue',
        'acougue',
        'hortifruti',
        'ifood',
        'burger',
        'pizzaria',
        'cafeteria',
        'bar ',
      ],
    ),
    _RegraCategoria(
      categoria: 'Saúde',
      termos: [
        'drogaria',
        'farmacia',
        'farmácia',
        'drogasil',
        'pacheco',
        'ultrafarma',
        'hospital',
        'clinica',
        'clínica',
        'laboratorio',
        'laboratório',
        'odont',
      ],
    ),
    _RegraCategoria(
      categoria: 'Transporte',
      termos: [
        'posto',
        'combustivel',
        'combustível',
        'shell',
        'ipiranga',
        'br distribuidora',
        'uber',
        '99 ',
        'estacionamento',
        'pedagio',
        'pedágio',
        'auto posto',
      ],
    ),
    _RegraCategoria(
      categoria: 'Educação',
      termos: [
        'livraria',
        'saraiva',
        'cultura',
        'escola',
        'faculdade',
        'universidade',
        'curso',
        'livr',
      ],
    ),
    _RegraCategoria(
      categoria: 'Casa',
      termos: [
        'leroy',
        'telhanorte',
        'casas bahia',
        'magazine luiza',
        'magalu',
        'moveis',
        'móveis',
        'construcao',
        'construção',
        'material de construcao',
      ],
    ),
    _RegraCategoria(
      categoria: 'Lazer',
      termos: [
        'cinema',
        'teatro',
        'ingresso',
        'parque',
        'netflix',
        'spotify',
        'steam',
        'playstation',
      ],
    ),
    _RegraCategoria(
      categoria: 'Assinaturas',
      termos: [
        'assinatura',
        'mensalidade',
        'plano ',
        'subscription',
      ],
    ),
    _RegraCategoria(
      categoria: 'Pets',
      termos: [
        'pet shop',
        'petshop',
        'veterin',
        'cobasi',
        'petz',
      ],
    ),
    _RegraCategoria(
      categoria: 'Contas',
      termos: [
        'energia',
        'agua',
        'água',
        'luz',
        'telefone',
        'internet',
        'vivo',
        'claro',
        'tim',
        'oi ',
      ],
    ),
  ];

  CategoriaModel? classificar({
    required List<CategoriaModel> categorias,
    String? estabelecimento,
    String? textoBruto,
  }) {
    final despesas = categorias.where((c) => c.tipo == 'Despesa').toList();
    if (despesas.isEmpty) return null;

    final texto = _normalizar([
      estabelecimento ?? '',
      textoBruto ?? '',
    ].join(' '));

    if (texto.isEmpty) {
      return _buscarPorNome(despesas, 'Outros');
    }

    var melhorRegra = '';
    var melhorScore = 0;

    for (final regra in _regras) {
      for (final termo in regra.termos) {
        if (texto.contains(_normalizar(termo))) {
          final score = termo.length;
          if (score > melhorScore) {
            melhorScore = score;
            melhorRegra = regra.categoria;
          }
        }
      }
    }

    if (melhorRegra.isNotEmpty) {
      return _buscarPorNome(despesas, melhorRegra) ??
          _buscarPorNome(despesas, 'Outros');
    }

    return _buscarPorNome(despesas, 'Outros');
  }

  CategoriaModel? _buscarPorNome(List<CategoriaModel> categorias, String nome) {
    final alvo = _normalizar(nome);
    for (final categoria in categorias) {
      if (_normalizar(categoria.nome) == alvo) return categoria;
    }
    return null;
  }

  String _normalizar(String valor) {
    return valor
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('â', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c');
  }
}

class _RegraCategoria {
  final String categoria;
  final List<String> termos;

  const _RegraCategoria({
    required this.categoria,
    required this.termos,
  });
}
