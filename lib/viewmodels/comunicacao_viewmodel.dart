import 'dart:async';
import 'package:flutter/material.dart';
import '../models/comunicacao_model.dart';
import '../models/notification_model.dart';
import '../core/services/notification_service.dart';
import '../repositories/comunicacao_repository.dart';

class ComunicacaoViewModel extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final ComunicacaoRepository _repository = ComunicacaoRepository();

  List<ComunicacaoModel> _historico = [];
  ComunicacaoModel? _comunicacaoAtual;
  Timer? _lembreteTimer;
  bool _jaMostrouHoje = false; // 🆕 Controle para não repetir

  List<ComunicacaoModel> get historico => List.unmodifiable(_historico);
  ComunicacaoModel? get comunicacaoAtual => _comunicacaoAtual;

  bool get temComunicacaoPendente =>
      _comunicacaoAtual != null &&
      !_comunicacaoAtual!.confirmada &&
      !_jaMostrouHoje; // 🆕 Só mostra 1 vez por sessão

  Future<void> carregarHistorico() async {
    _historico = await _repository.listar();
    notifyListeners();
  }

  void adicionarItem(String tipo, String nome, {String? detalhe}) {
    final hoje = DateTime.now();
    final hojeNormalizado = DateTime(hoje.year, hoje.month, hoje.day);

    // 🆕 Verifica se já confirmou hoje no histórico
    final temConfirmadaHoje = _historico.any(
      (c) => _isSameDay(c.data, hojeNormalizado) && c.confirmada,
    );

    if (temConfirmadaHoje) return;

    if (_comunicacaoAtual != null &&
        _isSameDay(_comunicacaoAtual!.data, hojeNormalizado)) {
      final novosItens = List<ItemComunicacao>.from(_comunicacaoAtual!.itens)
        ..add(ItemComunicacao(tipo: tipo, nome: nome, detalhe: detalhe));
      _comunicacaoAtual = _comunicacaoAtual!.copyWith(itens: novosItens);
    } else {
      _comunicacaoAtual = ComunicacaoModel(
        data: hojeNormalizado,
        itens: [ItemComunicacao(tipo: tipo, nome: nome, detalhe: detalhe)],
      );
    }

    notifyListeners();
  }

  void mostrarComunicacao(BuildContext context) {
    if (_comunicacaoAtual == null) return;
    if (_comunicacaoAtual!.confirmada) return;
    if (_jaMostrouHoje) return; // 🆕 Já mostrou, não mostra de novo

    _jaMostrouHoje = true; // 🆕 Marca que já mostrou

    final itens = _comunicacaoAtual!.itens;
    final receitas = itens.where((i) => i.tipo == 'Receita').toList();
    final despesas = itens.where((i) => i.tipo == 'Despesa').toList();
    final parcelas = itens.where((i) => i.tipo == 'Parcela').toList();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Text('✨', style: TextStyle(fontSize: 22)),
            SizedBox(width: 8),
            Text(
              'Lançamentos do dia',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (receitas.isNotEmpty) ...[
              _linha('💰', 'Receitas', receitas.map((i) => i.nome).join(', ')),
              const SizedBox(height: 6),
            ],
            if (despesas.isNotEmpty) ...[
              _linha('📤', 'Despesas', despesas.map((i) => i.nome).join(', ')),
              const SizedBox(height: 6),
            ],
            if (parcelas.isNotEmpty) ...[
              _linha(
                '📦',
                'Parcelas',
                parcelas.map((i) => i.descricao).join(', '),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _lembrarMaisTarde();
              Navigator.of(ctx).pop();
            },
            child: const Text('Lembrar depois'),
          ),
          ElevatedButton(
            onPressed: () {
              _confirmar();
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _linha(String emoji, String tipo, String nomes) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 6),
        Text(
          '$tipo: ',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        Expanded(child: Text(nomes, style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  void _confirmar() async {
    if (_comunicacaoAtual == null) return;

    _comunicacaoAtual = _comunicacaoAtual!.copyWith(
      visualizada: true,
      confirmada: true,
    );

    final id = await _repository.salvar(_comunicacaoAtual!);
    if (id > 0) {
      _comunicacaoAtual = _comunicacaoAtual!.copyWith(id: id);
      await _repository.salvarItens(id, _comunicacaoAtual!.itens);
    }

    _historico.insert(0, _comunicacaoAtual!);
    _comunicacaoAtual = null;
    _cancelarLembrete();
    notifyListeners();
  }

  void _lembrarMaisTarde() async {
    if (_comunicacaoAtual == null) return;

    final lembrarDepois = DateTime.now().add(const Duration(hours: 3));
    _comunicacaoAtual = _comunicacaoAtual!.copyWith(
      lembrarDepois: lembrarDepois,
    );

    _notificationService.scheduleNotification(
      id: _comunicacaoAtual.hashCode,
      title: '🔔 Lançamentos automáticos',
      body: 'Toque para revisar.',
      scheduledDate: lembrarDepois,
      priority: NotificationPriority.medium,
    );

    notifyListeners();
  }

  void _cancelarLembrete() {
    _lembreteTimer?.cancel();
    if (_comunicacaoAtual != null) {
      _notificationService.cancelNotification(_comunicacaoAtual.hashCode);
    }
  }

  void limparHistorico() async {
    await _repository.limparHistorico();
    _historico.clear();
    notifyListeners();
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  void dispose() {
    _lembreteTimer?.cancel();
    super.dispose();
  }
}
