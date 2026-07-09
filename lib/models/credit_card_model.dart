/// Entidade que representa um cartao de credito cadastrado.
class CreditCardModel {
  final int? id;
  final String nome;
  final String banco;
  final String bandeira;
  final String cor;
  final double limiteTotal;
  final double limiteUtilizado;
  final int diaFechamento;
  final int diaVencimento;
  final bool ativo;
  final String dataCriacao;

  const CreditCardModel({
    this.id,
    required this.nome,
    required this.banco,
    required this.bandeira,
    required this.cor,
    required this.limiteTotal,
    required this.limiteUtilizado,
    required this.diaFechamento,
    required this.diaVencimento,
    this.ativo = true,
    required this.dataCriacao,
  });

  /// Limite disponivel calculado automaticamente.
  double get limiteDisponivel {
    final value = limiteTotal - limiteUtilizado;
    return value < 0 ? 0 : value;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'banco': banco,
      'bandeira': bandeira,
      'cor': cor,
      'limiteTotal': limiteTotal,
      'limiteUtilizado': limiteUtilizado,
      'diaFechamento': diaFechamento,
      'diaVencimento': diaVencimento,
      'ativo': ativo ? 1 : 0,
      'dataCriacao': dataCriacao,
    };
  }

  factory CreditCardModel.fromMap(Map<String, dynamic> map) {
    return CreditCardModel(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      banco: map['banco'] as String,
      bandeira: map['bandeira'] as String,
      cor: map['cor'] as String,
      limiteTotal: (map['limiteTotal'] as num).toDouble(),
      limiteUtilizado: (map['limiteUtilizado'] as num?)?.toDouble() ?? 0,
      diaFechamento: (map['diaFechamento'] as int?) ?? 1,
      diaVencimento: (map['diaVencimento'] as int?) ?? 1,
      ativo: (map['ativo'] as int? ?? 1) == 1,
      dataCriacao: map['dataCriacao'] as String? ?? '',
    );
  }

  CreditCardModel copyWith({
    int? id,
    String? nome,
    String? banco,
    String? bandeira,
    String? cor,
    double? limiteTotal,
    double? limiteUtilizado,
    int? diaFechamento,
    int? diaVencimento,
    bool? ativo,
    String? dataCriacao,
  }) {
    return CreditCardModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      banco: banco ?? this.banco,
      bandeira: bandeira ?? this.bandeira,
      cor: cor ?? this.cor,
      limiteTotal: limiteTotal ?? this.limiteTotal,
      limiteUtilizado: limiteUtilizado ?? this.limiteUtilizado,
      diaFechamento: diaFechamento ?? this.diaFechamento,
      diaVencimento: diaVencimento ?? this.diaVencimento,
      ativo: ativo ?? this.ativo,
      dataCriacao: dataCriacao ?? this.dataCriacao,
    );
  }
}
