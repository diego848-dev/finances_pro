import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../constants/api_config.dart';
import '../models/financial_ai_models.dart';
import 'ai_provider.dart';

/// Provider que integra com a API do ChatGPT (OpenAI)
///
/// Este provider envia as mensagens e contexto financeiro para o ChatGPT
/// e retorna respostas personalizadas baseadas em IA.
class OpenAIFinancialAIProvider implements AIProvider {
  static const int _maxInsightMessageLength = 160;

  @override
  Future<AIReply> reply({
    required String userMessage,
    required AIContext context,
    required List<AIChatMessage> history,
  }) async {
    if (!ApiConfig.hasValidApiKey) {
      throw Exception('Chave API não configurada');
    }

    final payload = {
      'model': ApiConfig.chatGptModel,
      'temperature': 0.35,
      'max_tokens': 700,
      'messages': [
        {'role': 'system', 'content': _buildSystemPrompt(context)},
        ..._buildConversationHistory(history),
        {'role': 'user', 'content': userMessage},
      ],
    };

    final response = await http
        .post(
          Uri.parse('${ApiConfig.openaiBaseUrl}/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${ApiConfig.openaiApiKey}',
          },
          body: jsonEncode(payload),
        )
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Erro na API OpenAI (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('Resposta vazia da API OpenAI');
    }

    final first = choices.first as Map<String, dynamic>;
    final message = first['message'] as Map<String, dynamic>?;
    final content = (message?['content'] as String?)?.trim() ?? '';

    if (content.isEmpty) {
      throw Exception('Resposta inválida da API OpenAI');
    }

    return AIReply(text: content);
  }

  @override
  Future<AIInsight?> generateInsight({required AIContext context}) async {
    final prompt =
        'Com base no contexto financeiro, gere apenas UMA frase de insight financeiro acionável em português do Brasil.\n'
        'Use apenas dados reais e contextos existentes.\n'
        'O insight deve ser direto, profissional, sem emojis e com no máximo 140 caracteres.\n'
        'Priorize risco de saldo negativo, contas vencidas, uso de cartão ou oportunidades de economia.\n'
        'Não use listas, não crie dicas múltiplas e não invente informações.';

    final response = await reply(
      userMessage: prompt,
      context: context,
      history: const [],
    );

    return AIInsight(
      title: 'Painel financeiro dinâmico',
      message: _normalizeInsightMessage(response.text),
      greeting: _extractGreeting(context),
      emoji: _extractEmoji(context),
      priority: _calculateSeverity(context),
      createdAt: DateTime.now(),
      reason: 'openai_panoramic_auto_insight',
    );
  }

  String _extractGreeting(AIContext context) {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bom dia';
    if (hour < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  String _extractEmoji(AIContext context) {
    final snapshot = context.snapshot;
    if (snapshot.saldoDisponivel < 0) {
      return '😟';
    }
    if (snapshot.despesasMes > snapshot.receitasMes) {
      return '😕';
    }
    if (snapshot.percentualUsoLimiteCartao >= 0.8) {
      return '⚠️';
    }
    if (snapshot.economiaMes > snapshot.economiaMesAnterior) {
      return '😊';
    }
    return '👀';
  }

  int _calculateSeverity(AIContext context) {
    // 1 = high, 2 = medium, 3 = low
    if (context.snapshot.despesasMes > context.snapshot.receitasMes) {
      return 1;
    }
    if (context.snapshot.percentualUsoLimiteCartao > 0.8) {
      return 2;
    }
    return 3;
  }

  String _buildSystemPrompt(AIContext context) {
    final payload = jsonEncode(context.structured);
    return '${context.systemInstruction} '
        'Você deve responder apenas em português do Brasil e ser transparente quando dados não existirem. '
        'Contexto financeiro estruturado (JSON): $payload';
  }

  String _normalizeInsightMessage(String message) {
    final cleaned = message
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length <= _maxInsightMessageLength) {
      return cleaned;
    }
    return '${cleaned.substring(0, _maxInsightMessageLength - 1).trimRight()}…';
  }

  List<Map<String, String>> _buildConversationHistory(List<AIChatMessage> h) {
    return h
        .take(12)
        .map(
          (message) => {
            'role': message.role == AIMessageRole.user ? 'user' : 'assistant',
            'content': message.text,
          },
        )
        .toList();
  }
}
