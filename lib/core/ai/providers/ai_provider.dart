import '../models/financial_ai_models.dart';

abstract class AIProvider {
  Future<AIReply> reply({
    required String userMessage,
    required AIContext context,
    required List<AIChatMessage> history,
  });

  Future<AIInsight?> generateInsight({required AIContext context});
}
