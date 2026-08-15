class ComunicacaoModel {
  final int? id;
  final DateTime data;
  final List<ItemComunicacao> itens;
  final bool visualizada;
  final bool confirmada;
  final DateTime? lembrarDepois;

  const ComunicacaoModel({
    this.id,
    required this.data,
    required this.itens,
    this.visualizada = false,
    this.confirmada = false,
    this.lembrarDepois,
  });

  bool get isNova => !visualizada && !confirmada;

  ComunicacaoModel copyWith({
    int? id,
    DateTime? data,
    List<ItemComunicacao>? itens,
    bool? visualizada,
    bool? confirmada,
    DateTime? lembrarDepois,
  }) {
    return ComunicacaoModel(
      id: id ?? this.id,
      data: data ?? this.data,
      itens: itens ?? this.itens,
      visualizada: visualizada ?? this.visualizada,
      confirmada: confirmada ?? this.confirmada,
      lembrarDepois: lembrarDepois ?? this.lembrarDepois,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'data': data.toIso8601String(),
      'visualizada': visualizada ? 1 : 0,
      'confirmada': confirmada ? 1 : 0,
      'lembrarDepois': lembrarDepois?.toIso8601String(),
    };
  }
}

class ItemComunicacao {
  final String tipo; // 'Receita', 'Despesa', 'Parcela', 'Cartão'
  final String nome;
  final String? detalhe; // ex: "3/12" para parcelas

  const ItemComunicacao({
    required this.tipo,
    required this.nome,
    this.detalhe,
  });

  String get descricao {
    if (detalhe != null) return '$nome ($detalhe)';
    return nome;
  }
}