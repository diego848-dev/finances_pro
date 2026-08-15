import 'package:finances_pro/models/pending_launch_model.dart';
import 'package:finances_pro/viewmodels/pending_launch_viewmodel.dart';
import 'package:finances_pro/viewmodels/transacao_viewmodel.dart';
import 'package:finances_pro/views/notifications/pending_launch_notice_host.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class FakePendingLaunchViewModel extends PendingLaunchViewModel {
  PendingLaunchModel? _notice;
  bool _isProcessing = false;
  bool didLaunch = false;
  bool didDefer = false;

  void setNotice(PendingLaunchModel? value) {
    _notice = value;
    notifyListeners();
  }

  @override
  PendingLaunchModel? get activeNotice => _notice;

  @override
  bool get isProcessing => _isProcessing;

  @override
  Future<void> adiarAvisoAtivo() async {
    didDefer = true;
  }

  @override
  Future<void> lancarAvisoAtivo(TransacaoViewModel transacaoViewModel) async {
    didLaunch = true;
  }
}

class FakeTransacaoViewModel extends TransacaoViewModel {}

PendingLaunchModel _buildNotice() {
  return PendingLaunchModel(
    id: 1,
    sourceType: PendingLaunchSourceType.recurring,
    status: PendingLaunchStatus.queued,
    sourceId: 100,
    description: 'Assinatura streaming',
    amount: 59.9,
    transactionDate: '2026-08-02',
    categoryId: 1,
    transactionType: 'Despesa',
    paymentMethod: 'pix',
    createdAt: DateTime(2026, 8, 2),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (methodCall) async {
          if (methodCall.method == 'SystemSound.play') {
            return null;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('nao exibe card quando nao ha aviso ativo', (tester) async {
    final pendingVm = FakePendingLaunchViewModel();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PendingLaunchViewModel>.value(
            value: pendingVm,
          ),
          ChangeNotifierProvider<TransacaoViewModel>(
            create: (_) => FakeTransacaoViewModel(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PendingLaunchNoticeHost()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Lançar'), findsNothing);
    expect(find.text('Mais tarde'), findsNothing);
  });

  testWidgets('exibe card e aciona Mais tarde', (tester) async {
    final pendingVm = FakePendingLaunchViewModel()..setNotice(_buildNotice());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PendingLaunchViewModel>.value(
            value: pendingVm,
          ),
          ChangeNotifierProvider<TransacaoViewModel>(
            create: (_) => FakeTransacaoViewModel(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PendingLaunchNoticeHost()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Despesa pendente'), findsOneWidget);
    expect(find.text('Assinatura streaming'), findsOneWidget);

    await tester.tap(find.text('Mais tarde'));
    await tester.pumpAndSettle();

    expect(pendingVm.didDefer, isTrue);
  });

  testWidgets('exibe card e aciona Lancar', (tester) async {
    final pendingVm = FakePendingLaunchViewModel()..setNotice(_buildNotice());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PendingLaunchViewModel>.value(
            value: pendingVm,
          ),
          ChangeNotifierProvider<TransacaoViewModel>(
            create: (_) => FakeTransacaoViewModel(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: PendingLaunchNoticeHost()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Lançar'));
    await tester.pumpAndSettle();

    expect(pendingVm.didLaunch, isTrue);
  });
}
