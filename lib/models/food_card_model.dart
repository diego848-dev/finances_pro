/// Entidade que representa um vale alimentacao.
class FoodCardModel {
  final int? id;
  final String nome;
  final String operadora;
  final double saldoAtual;
  final double saldoInicial;
  final double valorRecarga;
  final int diaRecarga;
  final bool recorrente;
  final bool ativo;
  final String dataCriacao;
  final String? ultimaRecargaCompetencia;

  const FoodCardModel({
    this.id,
    required this.nome,
    required this.operadora,
    required this.saldoAtual,
    required this.saldoInicial,
    required this.valorRecarga,
    required this.diaRecarga,
    this.recorrente = false,
    this.ativo = true,
    required this.dataCriacao,
    this.ultimaRecargaCompetencia,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'operadora': operadora,
      'saldoAtual': saldoAtual,
      'saldoInicial': saldoInicial,
      'valorRecarga': valorRecarga,
      'diaRecarga': diaRecarga,
      'recorrente': recorrente ? 1 : 0,
      'ativo': ativo ? 1 : 0,
      'dataCriacao': dataCriacao,
      'ultimaRecargaCompetencia': ultimaRecargaCompetencia,
    };
  }

  factory FoodCardModel.fromMap(Map<String, dynamic> map) {
    return FoodCardModel(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      operadora: map['operadora'] as String,
      saldoAtual: (map['saldoAtual'] as num?)?.toDouble() ?? 0,
      saldoInicial: (map['saldoInicial'] as num?)?.toDouble() ?? 0,
      valorRecarga: (map['valorRecarga'] as num?)?.toDouble() ?? 0,
      diaRecarga: (map['diaRecarga'] as int?) ?? 1,
      recorrente: (map['recorrente'] as int? ?? 0) == 1,
      ativo: (map['ativo'] as int? ?? 1) == 1,
      dataCriacao: map['dataCriacao'] as String? ?? '',
      ultimaRecargaCompetencia: map['ultimaRecargaCompetencia'] as String?,
    );
  }

  FoodCardModel copyWith({
    int? id,
    String? nome,
    String? operadora,
    double? saldoAtual,
    double? saldoInicial,
    double? valorRecarga,
    int? diaRecarga,
    bool? recorrente,
    bool? ativo,
    String? dataCriacao,
    String? ultimaRecargaCompetencia,
  }) {
    return FoodCardModel(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      operadora: operadora ?? this.operadora,
      saldoAtual: saldoAtual ?? this.saldoAtual,
      saldoInicial: saldoInicial ?? this.saldoInicial,
      valorRecarga: valorRecarga ?? this.valorRecarga,
      diaRecarga: diaRecarga ?? this.diaRecarga,
      recorrente: recorrente ?? this.recorrente,
      ativo: ativo ?? this.ativo,
      dataCriacao: dataCriacao ?? this.dataCriacao,
      ultimaRecargaCompetencia:
          ultimaRecargaCompetencia ?? this.ultimaRecargaCompetencia,
    );
  }
}
