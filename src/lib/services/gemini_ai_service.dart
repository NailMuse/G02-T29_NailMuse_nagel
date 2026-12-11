import 'dart:convert';

import 'package:google_generative_ai/google_generative_ai.dart';

import '../models/design_request.dart';
import '../models/design_recommendation.dart';
import 'ai_service.dart';

class GeminiConfig {
  static const String apiKey =
      String.fromEnvironment('GEMINI_API_KEY');

  static const String model =
      String.fromEnvironment(
        'GEMINI_MODEL',
        defaultValue: 'gemini-3.5-flash-lite',
      );
}

class GeminiAiService implements AiService {
  GeminiAiService()
      : _model = GenerativeModel(
          model: GeminiConfig.model,
          apiKey: GeminiConfig.apiKey,
        );

  final GenerativeModel _model;

  @override
  Future<PriceEstimate> estimatePrice(
    PriceRequest request,
  ) async {
    return PriceEstimate(
      min: request.basePrice,
      max: request.basePrice + 10,
      note: 'Gemini price estimation coming soon.',
    );
  }

  @override
  Future<List<DesignRecommendation>>
      generateDesignRecommendations(
    DesignRequest request,
  ) async {
    final prompt = '''
You are a professional nail artist.

Recommend exactly 3 nail designs.

Customer preferences:
Colour: ${request.colour}
Style: ${request.style}
Shape: ${request.shape}

Return ONLY valid JSON.

Example:
[
  {
    "title": "French Nude Elegance",
    "description": "Soft nude tones with classic French tips."
  }
]
''';

    final response = await _model.generateContent(
      [Content.text(prompt)],
    );

    final text = response.text;

    if (text == null || text.isEmpty) {
      throw const AiException(
        'Gemini returned an empty response.',
      );
    }

    try {
      final decoded = jsonDecode(text);

      if (decoded is! List) {
        throw const FormatException();
      }

      return decoded.map<DesignRecommendation>((item) {
        return DesignRecommendation(
          title: item['title'] ?? 'Unknown Design',
          description:
              item['description'] ?? '',
        );
      }).toList();
    } catch (_) {
      throw const AiException(
        'Could not parse recommendation data.',
      );
    }
  }
}