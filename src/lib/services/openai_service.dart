// src/lib/services/openai_service.dart
// The real AiService. It calls the OpenAI API over HTTPS.
// The key is NOT in the code. It comes from the env file:
//   flutter run -d chrome --dart-define-from-file=env.json
// SDS: Section 3.3 (AiService), Section 6.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_service.dart';
import '../models/design_request.dart';
import '../models/design_recommendation.dart';

/// Settings read at build time (see env.example.json).
class AiConfig {
  static const String apiKey = String.fromEnvironment('OPENAI_API_KEY');
  static const String model =
      String.fromEnvironment('OPENAI_MODEL', defaultValue: 'gpt-4o-mini');
}

class OpenAiService implements AiService {
  OpenAiService({
    http.Client? client,
    String? apiKey,
    String? model,
    this.timeout = const Duration(seconds: 15),
    this.retryDelay = const Duration(seconds: 2),
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey ?? AiConfig.apiKey,
        _model = model ?? AiConfig.model;

  static final Uri _endpoint =
      Uri.parse('https://api.openai.com/v1/chat/completions');

  /// The estimate can be at most this much (RM) above the base price.
  static const double maxExtra = 60.0;

  final http.Client _client;
  final String _apiKey;
  final String _model;
  final Duration timeout;
  final Duration retryDelay;

  @override
  Future<PriceEstimate> estimatePrice(PriceRequest request) async {
    if (_apiKey.isEmpty) {
      throw const AiException('The AI key is not set.');
    }
    final response = await _post(_body(request));
    return _parse(response, request.basePrice);
  }

  Map<String, dynamic> _body(PriceRequest r) {
    final system = 'You help a small nail salon in Kuching, Malaysia. '
        'Reply ONLY with JSON: {"min": number, "max": number, "note": text}. '
        'Prices are in RM. The base price is ${r.basePrice}. '
        'Never go below the base price. '
        'Never go above base price + ${maxExtra.toInt()}.';
    final user = 'Service: ${r.serviceName}. '
        'Style: ${r.style ?? 'none'}. Colour: ${r.colour ?? 'none'}. '
        'Shape: ${r.shape ?? 'none'}. Notes: ${r.notes ?? ''}.';

    return {
      'model': _model,
      'messages': [
        {'role': 'system', 'content': system},
        {'role': 'user', 'content': user},
      ],
      'response_format': {'type': 'json_object'},
    };
  }

  Future<http.Response> _post(
    Map<String, dynamic> body, {
    bool retry = true,
  }) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            _endpoint,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_apiKey',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const AiException('The AI took too long to answer.');
    } catch (_) {
      throw const AiException('Cannot reach the AI. Check the internet.');
    }

    // Too many requests: wait, then try one more time.
    if (res.statusCode == 429 && retry) {
      await Future<void>.delayed(retryDelay);
      return _post(body, retry: false);
    }
    if (res.statusCode != 200) {
      throw AiException('The AI service gave an error (${res.statusCode}).');
    }
    return res;
  }

  PriceEstimate _parse(http.Response res, double base) {
    try {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final content = data['choices'][0]['message']['content'] as String;
      final json = jsonDecode(content) as Map<String, dynamic>;

      // Keep the range between the base price and base price + maxExtra.
      var min = ((json['min'] as num).toDouble())
          .clamp(base, base + maxExtra)
          .toDouble();
      var max = ((json['max'] as num).toDouble())
          .clamp(base, base + maxExtra)
          .toDouble();
      if (max < min) {
        final swap = min;
        min = max;
        max = swap;
      }
      return PriceEstimate(
        min: min,
        max: max,
        note: (json['note'] as String?) ?? '',
      );
    } catch (_) {
      throw const AiException('The AI reply was not understood.');
    }
  }

  @override
  Future<List<DesignRecommendation>>
      generateDesignRecommendations(
    DesignRequest request,
  ) async {
    return const [
      DesignRecommendation(
        title: 'Minimalist Nude',
        description:
            'Soft nude tones with a clean and elegant finish.',
      ),

      DesignRecommendation(
        title: 'French Elegance',
        description:
            'Classic French tips with a modern touch.',
      ),

      DesignRecommendation(
        title: 'Glitter Glam',
        description:
            'Subtle glitter accents for a sparkling look.',
      ),
    ];
  }

  /// FR-10: Legacy OpenAI chatbot implementation.
  /// Gemini is now the active AI provider.
  @override
  Future<String> sendChatMessage(String message) async {
    throw const AiException(
      'OpenAI chatbot is not configured. '
      'Please use the Gemini AI service.',
    );
  }
}
