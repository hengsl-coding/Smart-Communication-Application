import 'package:http/http.dart' as http;

import '../../../External_services/Gemini/gemini.dart';

export '../../../External_services/Gemini/gemini.dart' show GeminiException;

/// Asks Gemini for health and exercise suggestions (the prompt, rules and
/// reading the answer are in HealthSuggestionRepository).
class HealthSuggestionService {
  HealthSuggestionService(this._gemini);

  /// Lite first (the full model is often busy or out of free quota),
  /// then the full model, at most 4 tries of 15 s.
  factory HealthSuggestionService.standard({
    List<String>? apiKeys,
    http.Client? client,
  }) => HealthSuggestionService(
    GeminiExternal(
      client: client,
      apiKeys: apiKeys,
      models: const ['gemini-flash-lite-latest', 'gemini-flash-latest'],
      timeout: const Duration(seconds: 15),
      attemptsPerModel: 2,
      maxAttempts: 4,
    ),
  );

  final GeminiExternal _gemini;

  bool get isAvailable => _gemini.isConfigured;

  /// Gemini's JSON answer to [prompt]. Throws [GeminiException] when it
  /// cannot answer.
  Future<Map<String, dynamic>> askJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
  }) => _gemini.generateJson(system: system, prompt: prompt, schema: schema);
}
