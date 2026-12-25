import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/ai_config.dart';
import 'ai_prompt.dart';
import 'waste_analysis.dart';

/// AI isteği başarısız olduğunda ortaya çıkan hata türleri.
enum AiFailureKind {
  /// Seçili sağlayıcı için API anahtarı girilmemiş.
  missingKey,

  /// API anahtarı geçersiz veya yetkisiz.
  invalidKey,

  /// İstek/kota sınırı aşıldı (HTTP 429).
  quota,

  /// Ağ bağlantısı kurulamadı veya zaman aşımı oluştu.
  network,

  /// AI yanıtı beklenen JSON/biçimde değil.
  badResponse,

  /// Sağlayıcı sunucusu hata döndürdü.
  server,

  /// Beklenmeyen hata.
  unknown,
}

/// AI servis katmanından fırlatılan, kullanıcıya gösterilebilir hata.
class AiVisionException implements Exception {
  const AiVisionException(this.kind, [this.details]);

  final AiFailureKind kind;
  final String? details;

  @override
  String toString() => 'AiVisionException($kind, $details)';
}

/// Fotoğrafı görsel modele gönderip atık analizini döndüren servis.
abstract class AiVisionService {
  Future<WasteAnalysis> analyzeWaste({
    required Uint8List imageBytes,
    required String mimeType,
    required String languageCode,
  });
}

/// Google Gemini (`generateContent`) ile atık analizi.
class GeminiVisionService implements AiVisionService {
  GeminiVisionService({
    required this.apiKey,
    this.model = AiConfig.geminiModel,
    this.client,
    this.timeout = const Duration(seconds: 45),
  });

  final String apiKey;
  final String model;
  final Duration timeout;
  final http.Client? client;

  @override
  Future<WasteAnalysis> analyzeWaste({
    required Uint8List imageBytes,
    required String mimeType,
    required String languageCode,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    final payload = <String, dynamic>{
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': buildWasteAnalysisPrompt(languageCode: languageCode)},
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
      },
    };

    final response = await _postJson(
      uri,
      headers: {'x-goog-api-key': apiKey, 'content-type': 'application/json'},
      payload: payload,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiVisionException(
        _mapErrorKind(response.statusCode, response.body),
        'HTTP ${response.statusCode}: ${_shortBody(response.body)}',
      );
    }

    final text = _extractGeminiText(response.body);
    return _parseAnalysis(text);
  }

  Future<http.Response> _postJson(
    Uri uri, {
    required Map<String, String> headers,
    required Map<String, dynamic> payload,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      return await httpClient
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(timeout);
    } on TimeoutException catch (e) {
      throw AiVisionException(AiFailureKind.network, 'Zaman aşımı: $e');
    } on SocketException catch (e) {
      throw AiVisionException(AiFailureKind.network, e.message);
    } on HandshakeException catch (e) {
      throw AiVisionException(AiFailureKind.network, e.message);
    } on http.ClientException catch (e) {
      throw AiVisionException(AiFailureKind.network, e.message);
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }
}

/// OpenAI (`chat/completions`) ile atık analizi.
class OpenAiVisionService implements AiVisionService {
  OpenAiVisionService({
    required this.apiKey,
    this.model = AiConfig.openAiModel,
    this.client,
    this.timeout = const Duration(seconds: 45),
  });

  final String apiKey;
  final String model;
  final Duration timeout;
  final http.Client? client;

  @override
  Future<WasteAnalysis> analyzeWaste({
    required Uint8List imageBytes,
    required String mimeType,
    required String languageCode,
  }) async {
    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final payload = <String, dynamic>{
      'model': model,
      'messages': [
        {
          'role': 'system',
          'content': "You are EcoPoint's environmental waste analysis assistant. Always reply with a single valid JSON object only.",
        },
        {
          'role': 'user',
          'content': [
            {
              'type': 'text',
              'text': buildWasteAnalysisPrompt(languageCode: languageCode),
            },
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:$mimeType;base64,${base64Encode(imageBytes)}',
                'detail': 'low',
              },
            },
          ],
        },
      ],
      'response_format': {'type': 'json_object'},
      'temperature': 0.2,
    };

    final response = await _postJson(
      uri,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'content-type': 'application/json',
      },
      payload: payload,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiVisionException(
        _mapErrorKind(response.statusCode, response.body),
        'HTTP ${response.statusCode}: ${_shortBody(response.body)}',
      );
    }

    final text = _extractOpenAiText(response.body);
    return _parseAnalysis(text);
  }

  Future<http.Response> _postJson(
    Uri uri, {
    required Map<String, String> headers,
    required Map<String, dynamic> payload,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      return await httpClient
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(timeout);
    } on TimeoutException catch (e) {
      throw AiVisionException(AiFailureKind.network, 'Zaman aşımı: $e');
    } on SocketException catch (e) {
      throw AiVisionException(AiFailureKind.network, e.message);
    } on HandshakeException catch (e) {
      throw AiVisionException(AiFailureKind.network, e.message);
    } on http.ClientException catch (e) {
      throw AiVisionException(AiFailureKind.network, e.message);
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }
}

String _extractGeminiText(String body) {
  final decoded = _decodeBody(body);
  final candidates = decoded['candidates'];
  if (candidates is List && candidates.isNotEmpty) {
    final first = candidates.first;
    final content = first is Map ? first['content'] : null;
    final parts = content is Map ? content['parts'] : null;
    if (parts is List) {
      final answerParts = <String>[];
      final allParts = <String>[];
      for (final part in parts) {
        if (part is Map && part['text'] is String) {
          final text = part['text'] as String;
          allParts.add(text);
          // Gemini 2.5 "düşünme" parçaları nihai yanıt değildir; atla.
          if (part['thought'] != true) {
            answerParts.add(text);
          }
        }
      }
      final text = (answerParts.isNotEmpty ? answerParts : allParts)
          .join()
          .trim();
      if (text.isNotEmpty) return text;
    }
  }
  final feedback = decoded['promptFeedback'];
  final blockReason = feedback is Map ? feedback['blockReason'] : null;
  throw AiVisionException(
    AiFailureKind.badResponse,
    blockReason != null
        ? 'AI isteği engelledi: $blockReason'
        : 'AI yanıtında metin bulunamadı.',
  );
}

String _extractOpenAiText(String body) {
  final decoded = _decodeBody(body);
  final choices = decoded['choices'];
  if (choices is List && choices.isNotEmpty) {
    final first = choices.first;
    final message = first is Map ? first['message'] : null;
    final content = message is Map ? message['content'] : null;
    if (content is String && content.trim().isNotEmpty) {
      return content.trim();
    }
    if (content is List) {
      final buffer = StringBuffer();
      for (final part in content) {
        if (part is Map && part['text'] is String) {
          buffer.write(part['text']);
        }
      }
      final text = buffer.toString().trim();
      if (text.isNotEmpty) return text;
    }
  }
  throw const AiVisionException(
    AiFailureKind.badResponse,
    'AI yanıtında metin bulunamadı.',
  );
}

Map<String, dynamic> _decodeBody(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  } catch (_) {
    // Aşağıda ortak hata fırlatılır.
  }
  throw const AiVisionException(
    AiFailureKind.badResponse,
    'Sağlayıcı yanıtı JSON değil.',
  );
}

WasteAnalysis _parseAnalysis(String text) {
  try {
    return WasteAnalysis.fromAiJson(text);
  } on FormatException catch (e) {
    throw AiVisionException(AiFailureKind.badResponse, e.message);
  }
}

AiFailureKind _mapErrorKind(int statusCode, String body) {
  final lower = body.toLowerCase();
  final keyProblem =
      lower.contains('api_key_invalid') ||
      lower.contains('api key not valid') ||
      lower.contains('api key expired') ||
      lower.contains('invalid_api_key') ||
      lower.contains('incorrect api key');
  if (statusCode == 401 || statusCode == 403) return AiFailureKind.invalidKey;
  if (statusCode == 400 && keyProblem) return AiFailureKind.invalidKey;
  if (statusCode == 429) return AiFailureKind.quota;
  if (statusCode == 400 || statusCode == 413 || statusCode == 422) {
    return AiFailureKind.badResponse;
  }
  return AiFailureKind.server;
}

String _shortBody(String body) {
  final flat = body.replaceAll(RegExp(r'\s+'), ' ').trim();
  return flat.length <= 240 ? flat : '${flat.substring(0, 240)}…';
}
