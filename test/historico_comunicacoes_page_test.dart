import 'package:finances_pro/models/comunicacao_model.dart';
import 'package:finances_pro/models/categoria_model.dart';
import 'package:finances_pro/models/pending_launch_model.dart';
import 'package:finances_pro/viewmodels/categoria_viewmodel.dart';
import 'package:finances_pro/viewmodels/comunicacao_viewmodel.dart';
import 'package:finances_pro/viewmodels/pending_launch_viewmodel.dart';
import 'package:finances_pro/viewmodels/transacao_viewmodel.dart';
import 'package:finances_pro/views/notifications/historico_comunicacoes_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class FakeComunicacaoViewModel extends ComunicacaoViewModel {
  List<ComunicacaoModel> _historico = const [];

  @override
  List<ComunicacaoModel> get historico => _historico;

  @override
  Future<void> carregarHistorico() async {
    _historico = const [];
  }
}

class FakeCategoriaViewModel extends CategoriaViewModel {
  @override
  CategoriaModel? getById(int id) {
    if (id == 1) {
      return const CategoriaModel(
        id: 1,
        nome: 'Saude',
        icone: 0,
        cor: 0,
        tipo: 'Despesa',
      );
    }
    return null;
  }
}

class FakePendingLaunchViewModel extends PendingLaunchViewModel {
  List<PendingLaunchModel> _launches = [];
  bool didLaunch = false;
  PendingLaunchModel? launchedNotice;

  void setLaunches(List<PendingLaunchModel> value) {
    _launches = value;
    notifyListeners();
  }

  @override
  List<PendingLaunchModel> get pendingLaunches => List.unmodifiable(_launches);

  @override
  Future<void> carregarPendencias() async {}

  @override
  Future<void> lancarAviso(
    PendingLaunchModel notice,
    TransacaoViewModel transacaoViewModel,
  ) async {
    didLaunch = true;
    launchedNotice = notice;
  }
}

class FakeTransacaoViewModel extends TransacaoViewModel {}

PendingLaunchModel _pendingItem() {
  return PendingLaunchModel(
    id: 42,
    sourceType: PendingLaunchSourceType.recurring,
    status: PendingLaunchStatus.deferred,
    sourceId: 7,
    description: 'Academia',
    amount: 120.0,
    transactionDate: '2026-08-02',
    categoryId: 1,
    transactionType: 'Despesa',
    paymentMethod: 'pix',
    createdAt: DateTime(2026, 8, 2),
  );
}

void main() {
  testWidgets('botao Lancar no historico dispara lancamento da pendencia', (
    tester,
  ) async {
    final pendingVm = FakePendingLaunchViewModel()
      ..setLaunches([_pendingItem()]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CategoriaViewModel>(
            create: (_) => FakeCategoriaViewModel(),
          ),
          ChangeNotifierProvider<ComunicacaoViewModel>(
            create: (_) => FakeComunicacaoViewModel(),
          ),
          ChangeNotifierProvider<PendingLaunchViewModel>.value(
            value: pendingVm,
          ),
          ChangeNotifierProvider<TransacaoViewModel>(
            create: (_) => FakeTransacaoViewModel(),
          ),
        ],
        child: const MaterialApp(home: HistoricoComunicacoesPage()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Lançamentos pendentes'), findsOneWidget);
    expect(find.text('Academia'), findsOneWidget);
    expect(find.text('Lançar'), findsOneWidget);

    await tester.tap(find.text('Lançar'));
    await tester.pumpAndSettle();

    expect(pendingVm.didLaunch, isTrue);
    expect(pendingVm.launchedNotice?.id, 42);
    expect(pendingVm.launchedNotice?.description, 'Academia');
  });
}
