/// Configuração da API do ChatGPT
///
/// Para usar a integração com ChatGPT:
/// 1. Obtenha sua chave API em: https://platform.openai.com/api-keys
/// 2. Rode o app com --dart-define=OPENAI_API_KEY=sua_chave
/// 3. A chave será utilizada para fazer requisições à API da OpenAI
/// 4. Se a chave estiver vazia ou inválida, o app usará o modo offline (Local)

class ApiConfig {
  static const String openaiApiKey = String.fromEnvironment(
    'OPENAI_API_KEY',
    defaultValue: '',
  );

  // URL base da API da OpenAI
  static const String openaiBaseUrl = 'https://api.openai.com/v1';

  // Modelo do ChatGPT a ser utilizado
  static const String chatGptModel = String.fromEnvironment(
    'OPENAI_MODEL',
    defaultValue: 'gpt-4o-mini',
  );

  // Timeout para requisições (em segundos)
  static const Duration requestTimeout = Duration(seconds: 30);

  /// Verifica se a chave API está configurada
  static bool get hasValidApiKey {
    return openaiApiKey.trim().startsWith('sk-') &&
        openaiApiKey.trim().length > 20;
  }
}
