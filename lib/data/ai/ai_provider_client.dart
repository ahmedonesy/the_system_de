import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/ai_extraction.dart';
import '../local/database_service.dart';
import '../local/vault_service.dart';

class AiException implements Exception {
  const AiException(this.message, {this.statusCode, this.isCancelled = false});

  final String message;
  final int? statusCode;
  final bool isCancelled;

  @override
  String toString() => message;
}

class AiChatTurn {
  const AiChatTurn({required this.role, required this.content});
  final String role; // 'user' | 'assistant'
  final String content;
}

class AiProviderClient {
  AiProviderClient._();
  static final AiProviderClient instance = AiProviderClient._();

  final Random _random = Random();

  Future<(String, AiProviderType, String)> generateTextWithFailover({
    required AiProviderType primaryProvider,
    required Map<AiProviderType, String> modelsByProvider,
    required String systemPrompt,
    required String userPrompt,
    List<AiChatTurn> history = const [],
    bool jsonMode = false,
    bool useCache = true,
    AiCancelToken? cancelToken,
  }) async {
    final ordered = <AiProviderType>[
      primaryProvider,
      ...AiProviderType.values.where((p) => p != primaryProvider),
    ];

    Object? lastErr;
    for (final p in ordered) {
      if (cancelToken?.isCancelled == true) {
        throw const AiException('Request cancelled.', isCancelled: true);
      }
      final key = await VaultService.instance.getApiKey(p);
      if (key == null || key.isEmpty) continue;

      final model = modelsByProvider[p] ?? p.defaultModel;
      try {
        final text = await generateText(
          provider: p,
          model: model,
          systemPrompt: systemPrompt,
          userPrompt: userPrompt,
          history: history,
          jsonMode: jsonMode,
          useCache: useCache,
          cancelToken: cancelToken,
        );
        return (text, p, model);
      } on AiException catch (e) {
        if (e.isCancelled) rethrow;
        lastErr = e;
      } catch (e) {
        lastErr = e;
      }
    }

    if (lastErr != null) throw lastErr;
    throw const AiException(
      'No API key stored for any AI provider. Add one in Quick Setup or Vault & Sync.',
    );
  }

  Future<String> generateText({
    required AiProviderType provider,
    required String model,
    required String systemPrompt,
    required String userPrompt,
    List<AiChatTurn> history = const [],
    bool jsonMode = false,
    bool useCache = true,
    AiCancelToken? cancelToken,
    int maxRetries = 3,
  }) async {
    if (cancelToken?.isCancelled == true) {
      throw const AiException('Request cancelled.', isCancelled: true);
    }

    final apiKey = await VaultService.instance.getApiKey(provider);
    if (apiKey == null || apiKey.isEmpty) {
      throw AiException(
        'No API key stored for ${provider.displayName}. Add it in Vault & Sync.',
      );
    }

    final effectiveModel =
        model.trim().isEmpty ? provider.defaultModel : model.trim();

    final cacheKey = _computeHash(
      '${provider.name}|$effectiveModel|$jsonMode|$systemPrompt|$userPrompt|${history.map((e) => '${e.role}:${e.content}').join('|')}',
    );

    if (useCache) {
      final cached =
          await DatabaseService.instance.getCachedAiResponse(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
    }

    var attempt = 0;
    while (true) {
      if (cancelToken?.isCancelled == true) {
        throw const AiException('Request cancelled.', isCancelled: true);
      }

      final client = http.Client();
      cancelToken?.addListener(client.close);

      try {
        final rawText = switch (provider) {
          AiProviderType.gemini => await _callGemini(
              client: client,
              apiKey: apiKey,
              model: effectiveModel,
              systemPrompt: systemPrompt,
              userPrompt: userPrompt,
              history: history,
              jsonMode: jsonMode,
            ),
          AiProviderType.groq => await _callOpenAiCompatible(
              client: client,
              endpoint: 'https://api.groq.com/openai/v1/chat/completions',
              apiKey: apiKey,
              model: effectiveModel,
              systemPrompt: systemPrompt,
              userPrompt: userPrompt,
              history: history,
              jsonMode: jsonMode,
              extraHeaders: const {},
            ),
          AiProviderType.openrouter => await _callOpenAiCompatible(
              client: client,
              endpoint: 'https://openrouter.ai/api/v1/chat/completions',
              apiKey: apiKey,
              model: effectiveModel,
              systemPrompt: systemPrompt,
              userPrompt: userPrompt,
              history: history,
              jsonMode: jsonMode,
              extraHeaders: const {
                'HTTP-Referer': 'https://github.com/ahmedonesy/the_system_de',
                'X-Title': 'ARISE THE SYSTEM DE',
              },
            ),
        };

        if (useCache && rawText.trim().isNotEmpty) {
          await DatabaseService.instance.putCachedAiResponse(
            promptHash: cacheKey,
            provider: provider.name,
            model: effectiveModel,
            responseJson: rawText,
          );
        }
        return rawText;
      } on AiException catch (e) {
        if (e.isCancelled || cancelToken?.isCancelled == true) {
          throw const AiException('Request cancelled.', isCancelled: true);
        }
        final retryable = e.statusCode == 429 ||
            e.statusCode == 500 ||
            e.statusCode == 502 ||
            e.statusCode == 503 ||
            e.statusCode == 504;
        if (!retryable || attempt >= maxRetries) rethrow;
        attempt++;
        final backoffMs = (1000 * (1 << attempt)) + _random.nextInt(500);
        await Future<void>.delayed(Duration(milliseconds: backoffMs));
      } on http.ClientException catch (e) {
        if (cancelToken?.isCancelled == true) {
          throw const AiException('Request cancelled.', isCancelled: true);
        }
        if (attempt >= maxRetries) {
          throw AiException('Network error: ${e.message}');
        }
        attempt++;
        await Future<void>.delayed(Duration(seconds: 1 << attempt));
      } finally {
        client.close();
      }
    }
  }

  Future<String> _callGemini({
    required http.Client client,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userPrompt,
    required List<AiChatTurn> history,
    required bool jsonMode,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
    );

    final contents = <Map<String, dynamic>>[
      for (final turn in history)
        {
          'role': turn.role == 'assistant' ? 'model' : 'user',
          'parts': [
            {'text': turn.content}
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': userPrompt}
        ],
      },
    ];

    final payload = <String, dynamic>{
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt}
        ],
      },
      'contents': contents,
      'generationConfig': <String, dynamic>{
        'temperature': jsonMode ? 0.2 : 0.6,
        if (jsonMode) 'responseMimeType': 'application/json',
      },
    };

    final response = await client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiException(
        'Gemini error (${response.statusCode}): ${_extractApiError(response.body)}',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw const AiException('Gemini returned no candidates.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List?;
    if (parts == null || parts.isEmpty) {
      throw const AiException('Gemini returned empty response parts.');
    }
    return parts.map((p) => (p['text'] as String?) ?? '').join('\n').trim();
  }

  Future<String> _callOpenAiCompatible({
    required http.Client client,
    required String endpoint,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userPrompt,
    required List<AiChatTurn> history,
    required bool jsonMode,
    required Map<String, String> extraHeaders,
  }) async {
    final uri = Uri.parse(endpoint);

    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      for (final turn in history) {'role': turn.role, 'content': turn.content},
      {'role': 'user', 'content': userPrompt},
    ];

    final payload = <String, dynamic>{
      'model': model,
      'messages': messages,
      'temperature': jsonMode ? 0.2 : 0.6,
      if (jsonMode) 'response_format': {'type': 'json_object'},
    };

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
      ...extraHeaders,
    };

    final response = await client
        .post(uri, headers: headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiException(
        'API error (${response.statusCode}): ${_extractApiError(response.body)}',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List?;
    if (choices == null || choices.isEmpty) {
      throw const AiException('Provider returned no choices.');
    }
    final msg = choices.first['message'] as Map<String, dynamic>?;
    final text = (msg?['content'] as String?) ?? '';
    if (text.trim().isEmpty) {
      throw const AiException('Provider returned empty message content.');
    }
    return text.trim();
  }

  String _extractApiError(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map<String, dynamic> && err['message'] != null) {
          return err['message'].toString();
        }
        if (decoded['message'] != null) return decoded['message'].toString();
      }
    } catch (_) {}
    return body.length > 180 ? '${body.substring(0, 180)}...' : body;
  }

  String _computeHash(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }
}
