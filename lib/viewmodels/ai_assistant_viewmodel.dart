import 'dart:async';

import 'package:flutter/material.dart';

import '../core/ai/models/financial_ai_models.dart';
import '../core/ai/providers/hybrid_financial_ai_provider.dart';
import '../core/ai/services/financial_ai_autonomy_service.dart';
import '../core/ai/services/financial_assistant_service.dart';
import '../core/database/database_helper.dart';

class AIAssistantViewModel extends ChangeNotifier {
  AIAssistantViewModel({
    FinancialAssistantService? service,
    FinancialAIAutonomyService? autonomyService,
  }) : _service = service ?? FinancialAssistantService(),
       _autonomyService = autonomyService ?? FinancialAIAutonomyService();

  final FinancialAssistantService _service;
  final FinancialAIAutonomyService _autonomyService;

  final List<AIChatMessage> _messages = [];

  AISmartTipsState? _smartTipsState;
  int _currentTipIndex = 0;
  bool _isSending = false;
  bool _isLoadingTips = false;
  bool _initialized = false;
  AIConnectionStatus _connectionStatus = AIConnectionStatus.connecting;
  bool _onlineEnabled = true;
  bool _queuedTipsRefresh = false;
  bool _queuedTipsForce = false;
  String? _lastIntent;
  List<String> _liveFocusTips = const [];
  String _liveFocusTitle = 'Dica em foco';

  AIInsight? _currentInsight;
  FinancialSnapshot? _currentSnapshot;
  DateTime? _lastInsightAt;
  List<String> _currentEvents = const [];
  bool _isAnalyzingAICard = false;
  bool _queuedAnalysis = false;
  bool _analysisForce = false;
  String _aiCardStatus = 'Aguardando dados...';
  Timer? _analysisTimer;
  StreamSubscription<void>? _dbSubscription;

  List<AIChatMessage> get messages => List.unmodifiable(_messages);
  List<AISmartTip> get smartTips => _smartTipsState?.tips ?? const [];
  AISmartTip? get currentSmartTip {
    final tips = smartTips;
    if (tips.isEmpty) return null;
    return tips[_currentTipIndex % tips.length];
  }

  bool get isSending => _isSending;
  bool get isLoadingTips => _isLoadingTips;
  AIConnectionStatus get connectionStatus => _connectionStatus;
  bool get onlineEnabled => _onlineEnabled;
  List<String> get liveFocusTips => List.unmodifiable(_liveFocusTips);
  String get liveFocusTitle => _liveFocusTitle;

  AIInsight? get currentInsight => _currentInsight;
  FinancialSnapshot? get currentSnapshot => _currentSnapshot;
  DateTime? get lastInsightAt => _lastInsightAt;
  List<String> get currentEvents => List.unmodifiable(_currentEvents);
  bool get isAnalyzingAICard => _isAnalyzingAICard;
  String get aiCardStatus => _aiCardStatus;

  /// True se conectado ao ChatGPT via API
  bool get isOnline => _connectionStatus == AIConnectionStatus.online;

  /// True se usando modo offline local
  bool get isOffline => _connectionStatus == AIConnectionStatus.offline;

  /// String para exibição na UI
  String get connectionStatusText {
    switch (_connectionStatus) {
      case AIConnectionStatus.online:
        return '🟢 Online';
      case AIConnectionStatus.offline:
        return '⚫ Offline';
      case AIConnectionStatus.connecting:
        return '🟡 Conectando...';
      case AIConnectionStatus.disabled:
        return '⚪ Online desativado';
    }
  }

  List<String> get quickSuggestions => const [
    'Quanto gastei este mês?',
    'Quanto recebi?',
    'Quanto economizei?',
    'Qual minha maior despesa?',
    'Quanto posso gastar por dia?',
    'Estou gastando acima da média?',
    'Como melhorar minhas finanças?',
  ];

  Future<void> initialize() async {
    if (_initialized) return;

    _onlineEnabled = await _service.isOnlineEnabled();

    // Inicializar os serviços de IA
    await _service.initialize();
    await _autonomyService.initialize();

    // Atualizar status de conexão
    final status = _service.connectionStatus;
    if (status != null) {
      _connectionStatus = status;
    }

    _messages.addAll(await _service.loadHistory());
    _truncateHistory();
    if (_messages.isEmpty) {
      _messages.add(
        AIChatMessage(
          role: AIMessageRole.assistant,
          text:
              '${_greetingByHour()}! Sou seu Assistente Financeiro. Posso te ajudar com gastos, receitas, economia e tendências dos seus dados.',
          createdAt: DateTime.now(),
        ),
      );
    }

    _smartTipsState = await _service.loadCachedSmartTips();
    await refreshSmartTips(force: true);
    await refreshAICard(force: true);

    // Listen for DB-level change notifications to trigger reanalysis.
    _dbSubscription = DatabaseHelper.instance.onChange.listen((_) {
      onBankDataChanged();
    });

    _startAICardTimer();
    _initialized = true;
    notifyListeners();
  }

  Future<void> sendMessage(String input) async {
    final text = input.trim();
    if (text.isEmpty || _isSending) return;

    _updateLiveFocusByIntent(text);

    final userMessage = AIChatMessage(
      role: AIMessageRole.user,
      text: text,
      createdAt: DateTime.now(),
    );

    _messages.add(userMessage);
    _isSending = true;
    notifyListeners();

    try {
      final reply = await _service.ask(userMessage: text, history: _messages);
      final status = _service.connectionStatus;
      if (status != null) {
        _connectionStatus = status;
      }
      _messages.add(
        AIChatMessage(
          role: AIMessageRole.assistant,
          text: reply.text,
          createdAt: DateTime.now(),
        ),
      );
      _truncateHistory();
      await _service.saveHistory(_messages);
      await refreshSmartTips(force: false);
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  void _truncateHistory({int keep = 15}) {
    if (_messages.length <= keep) return;
    final removeCount = _messages.length - keep;
    _messages.removeRange(0, removeCount);
  }

  Future<void> setOnlineEnabled(bool value) async {
    _onlineEnabled = value;
    notifyListeners();

    await _service.setOnlineEnabled(value);
    await _autonomyService.initialize();

    final status = _service.connectionStatus;
    if (status != null) {
      _connectionStatus = status;
    }
    notifyListeners();
  }

  Future<void> refreshAICard({bool force = false}) async {
    if (_isAnalyzingAICard) {
      _queuedAnalysis = true;
      _analysisForce = _analysisForce || force;
      return;
    }

    _isAnalyzingAICard = true;
    _aiCardStatus = 'Analisando dados...';
    notifyListeners();

    try {
      final result = await _autonomyService.analyze(force: force);
      _currentInsight = result.insight;
      _currentSnapshot = result.snapshot;
      _currentEvents = result.events;
      _lastInsightAt = result.generatedAt;
      _aiCardStatus = result.isOnline ? 'Online' : 'Offline';
    } finally {
      _isAnalyzingAICard = false;
      notifyListeners();
      if (_queuedAnalysis) {
        final queuedForce = _analysisForce;
        _queuedAnalysis = false;
        _analysisForce = false;
        Future.microtask(() => refreshAICard(force: queuedForce));
      }
    }
  }

  void _startAICardTimer() {
    _analysisTimer?.cancel();
    _analysisTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_isAnalyzingAICard) return;
      refreshAICard(force: true);
    });
  }

  void onBankDataChanged() {
    refreshAICard(force: true);
  }

  @override
  void dispose() {
    _analysisTimer?.cancel();
    _dbSubscription?.cancel();
    super.dispose();
  }

  Future<void> refreshSmartTips({bool force = false}) async {
    if (_isLoadingTips) {
      _queuedTipsRefresh = true;
      _queuedTipsForce = _queuedTipsForce || force;
      return;
    }

    _isLoadingTips = true;
    notifyListeners();

    try {
      final state = await _service.refreshSmartTips(force: force);
      final status = _service.connectionStatus;
      if (status != null) {
        _connectionStatus = status;
      }
      _smartTipsState = state;
      final tipCount = smartTips.length;
      if (tipCount > 0) {
        _currentTipIndex = _currentTipIndex % tipCount;
      }
    } finally {
      _isLoadingTips = false;
      notifyListeners();

      if (_queuedTipsRefresh) {
        final queuedForce = _queuedTipsForce;
        _queuedTipsRefresh = false;
        _queuedTipsForce = false;
        Future.microtask(() {
          refreshSmartTips(force: queuedForce);
        });
      }
    }
  }

  void advanceSmartTip() {
    final tips = smartTips;
    if (tips.length <= 1) return;
    _currentTipIndex = (_currentTipIndex + 1) % tips.length;
    notifyListeners();
  }

  String _greetingByHour() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bom dia';
    if (hour < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  void _updateLiveFocusByIntent(String rawInput) {
    final text = _normalize(rawInput);

    if (_containsAny(text, ['economizar', 'economia', 'guardar dinheiro'])) {
      _lastIntent = 'economizar';
      _liveFocusTitle = 'Plano para economizar';
      _liveFocusTips = [
        'Defina um teto diario e respeite pelo menos 7 dias seguidos.',
        'Corte primeiro a categoria que mais pesa no mes.',
        'Antes de comprar algo fora da lista, espere 24h.',
      ];
      return;
    }

    if (_containsAny(text, ['quero comprar', 'comprar', 'parcelar', 'meta'])) {
      _lastIntent = 'compra_planejada';
      _liveFocusTitle = 'Plano para comprar com seguranca';
      _liveFocusTips = [
        'Reserve parte da sua proxima receita antes de gastar com variaveis.',
        'Simule compra a vista vs parcelado e escolha menor impacto no mes.',
        'So avance se o saldo previsto continuar positivo apos a compra.',
      ];
      return;
    }

    if (_containsAny(text, ['cartao', 'fatura', 'limite'])) {
      _lastIntent = 'cartao';
      _liveFocusTitle = 'Plano para cartao';
      _liveFocusTips = [
        'Evite novas parcelas ate reduzir o uso do limite.',
        'Priorize quitar a fatura antes do vencimento.',
      ];
      return;
    }

    if (_containsAny(text, ['recebi', 'receita', 'salario'])) {
      _lastIntent = 'receita';
      _liveFocusTitle = 'Uso inteligente da receita';
      _liveFocusTips = [
        'Distribua a entrada: contas fixas, reserva e so depois gastos livres.',
        'Aumente a reserva no mesmo dia da entrada para nao perder controle.',
      ];
      return;
    }

    if (_lastIntent == null) {
      _liveFocusTips = const [];
      _liveFocusTitle = 'Dica em foco';
    }
  }

  bool _containsAny(String text, List<String> patterns) {
    for (final pattern in patterns) {
      if (text.contains(pattern)) return true;
    }
    return false;
  }

  String _normalize(String value) {
    final lower = value.toLowerCase();
    return lower
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ã', 'a')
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
