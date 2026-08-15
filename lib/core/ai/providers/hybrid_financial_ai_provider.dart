import '../../constants/api_config.dart';
import '../models/financial_ai_models.dart';
import 'ai_provider.dart';
import 'local_financial_ai_provider.dart';
import 'openai_financial_ai_provider.dart';

/// Status de conexão do assistente de IA
enum AIConnectionStatus {
  /// Conectado à API online do ChatGPT
  online,

  /// Usando modo offline local
  offline,

  /// Modo online desativado pelo usuário
  disabled,

  /// Tentando conectar
  connecting,
}

/// Provider híbrido que alterna entre OpenAI e modo local
///
/// Estratégia:
/// 1. Se a API key está configurada: tenta usar OpenAI
/// 2. Se falhar ou não está configurada: usa LocalFinancialAIProvider
/// 3. Fornece status de conexão para exibição na UI
class HybridFinancialAIProvider implements AIProvider {
  HybridFinancialAIProvider() {
    _openaiProvider = OpenAIFinancialAIProvider();
    _localProvider = LocalFinancialAIProvider();
  }

  late final OpenAIFinancialAIProvider _openaiProvider;
  late final LocalFinancialAIProvider _localProvider;

  /// Status atual da conexão
  AIConnectionStatus _connectionStatus = AIConnectionStatus.connecting;

  /// Indica se conseguiu conectar com sucesso no OpenAI
  bool _openaiAvailable = false;
  bool _onlineEnabled = true;

  AIConnectionStatus get connectionStatus => _connectionStatus;
  bool get isOnline => _connectionStatus == AIConnectionStatus.online;
  bool get isOffline => _connectionStatus == AIConnectionStatus.offline;
  bool get onlineEnabled => _onlineEnabled;

  void setOnlineEnabled(bool value) {
    _onlineEnabled = value;
    if (!value) {
      _connectionStatus = AIConnectionStatus.disabled;
      _openaiAvailable = false;
    }
  }

  /// Inicializar verificando disponibilidade do OpenAI
  Future<void> initialize() async {
    _connectionStatus = AIConnectionStatus.connecting;

    if (!_onlineEnabled) {
      _connectionStatus = AIConnectionStatus.disabled;
      _openaiAvailable = false;
      return;
    }

    // Se não tem chave API configurada, usar modo offline
    if (!ApiConfig.hasValidApiKey) {
      _connectionStatus = AIConnectionStatus.offline;
      _openaiAvailable = false;
      return;
    }

    // Tentar verificar conexão com OpenAI
    // (Em produção, fazer um ping leve ou verificar a validade da chave)
    await Future.delayed(const Duration(milliseconds: 500));

    // Por enquanto, assumir que funciona se tem chave válida
    _openaiAvailable = true;
    _connectionStatus = AIConnectionStatus.online;
  }

  @override
  Future<AIReply> reply({
    required String userMessage,
    required AIContext context,
    required List<AIChatMessage> history,
  }) async {
    // Tentar usar OpenAI primeiro
    if (_openaiAvailable && ApiConfig.hasValidApiKey) {
      try {
        final result = await _openaiProvider.reply(
          userMessage: userMessage,
          context: context,
          history: history,
        );
        _connectionStatus = AIConnectionStatus.online;
        return result;
      } catch (e) {
        // Se falhar, cair para local
        _connectionStatus = AIConnectionStatus.offline;
        _openaiAvailable = false;
      }
    }

    // Fallback para modo local
    _connectionStatus = _onlineEnabled
        ? AIConnectionStatus.offline
        : AIConnectionStatus.disabled;
    return _localProvider.reply(
      userMessage: userMessage,
      context: context,
      history: history,
    );
  }

  @override
  Future<AIInsight?> generateInsight({required AIContext context}) async {
    // Tentar usar OpenAI primeiro
    if (_openaiAvailable && ApiConfig.hasValidApiKey) {
      try {
        final result = await _openaiProvider.generateInsight(context: context);
        _connectionStatus = AIConnectionStatus.online;
        return result;
      } catch (e) {
        // Se falhar, cair para local
        _connectionStatus = AIConnectionStatus.offline;
        _openaiAvailable = false;
      }
    }

    // Fallback para modo local
    _connectionStatus = _onlineEnabled
        ? AIConnectionStatus.offline
        : AIConnectionStatus.disabled;
    return _localProvider.generateInsight(context: context);
  }
}
