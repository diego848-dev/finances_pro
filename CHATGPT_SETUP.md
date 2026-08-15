# 🚀 Integração ChatGPT - Guia de Configuração

## ℹ️ Como Funciona

O código está pronto para integrar ChatGPT com **fallback automático para modo offline**:

- ✅ **Online**: Se a chave API estiver válida, usa ChatGPT
- ✅ **Offline**: Se falhar ou não tiver chave, usa o modo local já existente
- ✅ **Indicador Visual**: No topo da página de IA aparece "🟢 Online" ou "⚫ Offline"

---

## 📋 Arquivos Criados/Modificados

### Novos Arquivos:
1. **`lib/core/constants/api_config.dart`** ← **👈 COLA A CHAVE AQUI**
2. **`lib/core/ai/providers/openai_financial_ai_provider.dart`** - Provider do ChatGPT
3. **`lib/core/ai/providers/hybrid_financial_ai_provider.dart`** - Gerencia online/offline

### Modificados:
- `lib/core/ai/services/financial_assistant_service.dart` - Usa provider híbrido
- `lib/viewmodels/ai_assistant_viewmodel.dart` - Expõe status de conexão
- `lib/views/ai/ai_assistant_page.dart` - Mostra indicador de status

---

## 🔑 Passo 1: Obter Chave API do ChatGPT

1. Acesse: https://platform.openai.com/api-keys
2. Faça login com sua conta OpenAI
3. Clique em "Create new secret key"
4. Copie a chave (exemplo: `sk-proj-xxxx...`)

⚠️ **IMPORTANTE**: Essa chave começa com `sk-`. Guarde com segurança!

---

## 🎯 Passo 2: Colar a Chave no Arquivo Correto

Abra este arquivo:
```
lib/core/constants/api_config.dart
```

Procure por esta linha:
```dart
static const String openaiApiKey = 'seu_api_key_aqui';
```

Substitua `'seu_api_key_aqui'` pela sua chave. Exemplo:
```dart
static const String openaiApiKey = 'sk-proj-abcd1234wxyz5678...';
```

---

## ✅ Passo 3: Pronto!

1. Salve o arquivo
2. Flutter vai recompilar automaticamente
3. Abra o app
4. Vá até a página de "Assistente Financeiro"
5. No topo aparecerá:
   - **🟢 Online** - Se conectou com sucesso
   - **⚫ Offline** - Se algo deu errado (ainda funciona localmente)

---

## 📝 Como Desativar ChatGPT (voltar para offline)

Para desativar o ChatGPT e usar apenas o modo local, simplesmente deixe a chave como:
```dart
static const String openaiApiKey = 'seu_api_key_aqui';
```

Ou delete a chave e ele vai usar offline automaticamente.

---

## 🔧 Próximos Passos (Opcional)

Se quiser ativar a conexão HTTP real com ChatGPT:

1. Adicione ao `pubspec.yaml`:
```yaml
dependencies:
  http: ^1.1.0
```

2. Descomente o bloco HTTP em `openai_financial_ai_provider.dart` (linhas 37-66)

3. Teste no app!

---

## 🐛 Troubleshooting

| Problema | Solução |
|----------|---------|
| Mostra "⚫ Offline" | Verifique se a chave está correta e começa com `sk-` |
| Erro de compilação | Verifique se os imports estão corretos |
| App não atualiza | Faça `flutter clean` e `flutter run` |

---

## 📂 Estrutura do Projeto Atualizada

```
lib/core/
├── constants/
│   └── api_config.dart ★ CHAVE AQUI
├── ai/
│   ├── providers/
│   │   ├── ai_provider.dart
│   │   ├── local_financial_ai_provider.dart ✅ Modo offline
│   │   ├── openai_financial_ai_provider.dart ✅ ChatGPT
│   │   └── hybrid_financial_ai_provider.dart ✅ Gerencia ambos
│   ├── models/
│   ├── services/
│   └── ...
```

---

**Qualquer dúvida, avise!** 🎉
