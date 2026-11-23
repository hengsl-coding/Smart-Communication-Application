import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'gemini_config.dart';

/// Gemini could not give an answer (no key, offline, busy, or an answer
/// that was not the JSON asked for).
class GeminiException implements Exception {
  const GeminiException(this.message);

  final String message;

  @override
  String toString() => 'GeminiException($message)';
}

/// Gateway to the Gemini API (Google AI Studio, REST): one prompt in, one
/// JSON object out, shaped by a response schema.
///
/// Models are tried in order: when one is busy (Google answers "high
/// demand" now and then) or fails, the next one is asked, and each with
/// every key in [GeminiConfig.apiKeys]. The `-latest` names always point
/// at Google's newest stable model of that size.
class GeminiExternal {
  GeminiExternal({
    http.Client? client,
    List<String>? apiKeys,
    this.models = const ['gemini-flash-latest', 'gemini-flash-lite-latest'],
    this.timeout = const Duration(seconds: 15),
    this.maxAttempts,
    this.attemptsPerModel,
  }) : _client = client ?? http.Client(),
       _apiKeys = apiKeys ?? GeminiConfig.apiKeys;

  final http.Client _client;
  final List<String> _apiKeys;
  final List<String> models;

  /// Longest wait for one model's answer.
  final Duration timeout;

  /// At most this many requests per question (`null`: every model with
  /// every key). Keeps a voice assistant from waiting too long.
  final int? maxAttempts;

  /// At most this many keys tried per model before the next model
  /// (`null`: every key), so a busy model does not use up the wait.
  final int? attemptsPerModel;

  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models';

  bool get isConfigured => _apiKeys.isNotEmpty;

  /// Model and key pairs that just refused, shared by every feature, and
  /// until when each is tried last: its quota is used up (HTTP 429, for 15
  /// minutes), or it was busy or too slow (for 1 minute). With several
  /// keys, the ones that can answer are asked first, so the wait is short.
  static final Map<String, DateTime> _restingUntil = {};

  /// Forgets which keys refused (for tests).
  @visibleForTesting
  static void forgetRests() => _restingUntil.clear();

  static const Duration _quotaRest = Duration(minutes: 15);
  static const Duration _busyRest = Duration(minutes: 1);

  static bool _resting(String model, String key) {
    final until = _restingUntil['$model|$key'];
    return until != null && DateTime.now().isBefore(until);
  }

  static void _rest(String model, String key, Duration time) =>
      _restingUntil['$model|$key'] = DateTime.now().add(time);

  /// Asks Gemini [prompt] with the [system] instruction and returns the
  /// answer, which follows [schema] (an OpenAPI-style object schema).
  /// Throws [GeminiException] when no model could answer.
  ///
  /// [media] adds a file to the question (for example a voice recording,
  /// with its MIME type), sent inline with the prompt.
  Future<Map<String, dynamic>> generateJson({
    required String system,
    required String prompt,
    required Map<String, Object?> schema,
    ({String mimeType, Uint8List bytes})? media,
  }) async {
    if (!isConfigured) throw const GeminiException('No API key');
    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': system},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
            if (media != null)
              {
                'inline_data': {
                  'mime_type': media.mimeType,
                  'data': base64Encode(media.bytes),
                },
              },
          ],
        },
      ],
      'generationConfig': {
        // The same messages should give the same answer.
        'temperature': 0,
        'responseMimeType': 'application/json',
        'responseSchema': schema,
      },
    });
    Object? lastError;
    var attempts = 0;
    for (final model in models) {
      var tried = 0;
      // Keys that just refused this model are asked last.
      final keys = [
        for (final key in _apiKeys)
          if (!_resting(model, key)) key,
        for (final key in _apiKeys)
          if (_resting(model, key)) key,
      ];
      for (final key in keys) {
        if (maxAttempts != null && attempts >= maxAttempts!) break;
        if (attemptsPerModel != null && tried >= attemptsPerModel!) break;
        tried++;
        attempts++;
        try {
          final response = await _client
              .post(
                Uri.parse('$_endpoint/$model:generateContent'),
                headers: {
                  'content-type': 'application/json',
                  'x-goog-api-key': key,
                },
                body: body,
              )
              .timeout(timeout);
          if (response.statusCode != 200) {
            lastError = 'HTTP ${response.statusCode} from $model';
            if (response.statusCode == 429) {
              _rest(model, key, _quotaRest);
            } else if (response.statusCode >= 500) {
              _rest(model, key, _busyRest);
            }
            continue;
          }
          return _answer(utf8.decode(response.bodyBytes));
        } on TimeoutException {
          lastError = 'Timed out: $model';
          // Too slow now: the next model rather than waiting again.
          _rest(model, key, _busyRest);
          break;
        } on GeminiException catch (e) {
          lastError = e.message;
        } on Exception catch (e) {
          // Offline, DNS and similar: another model will not help.
          throw GeminiException('$e');
        }
      }
    }
    debugPrint('Gemini unavailable: $lastError');
    throw GeminiException('$lastError');
  }

  static Map<String, dynamic> _answer(String raw) {
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final text =
          ((((json['candidates'] as List).first as Map)['content']
                      as Map)['parts']
                  as List)
              .map((p) => (p as Map)['text'] as String? ?? '')
              .join();
      return jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      throw const GeminiException('Unexpected answer');
    }
  }
}
