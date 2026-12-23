// src/lib/services/gemini_price_logic.dart
// FR-09: the prompt and the reply reader for the AI price estimate.
// GeminiAiService calls these two functions. They use no internet,
// so unit tests can check them directly.
// SDS: Section 3.3.2 (FR-09), Section 6.

import 'dart:convert';

import 'ai_service.dart';

/// The estimate can be at most this much (RM) above the base price.
const double kMaxPriceExtra = 60.0;

/// Builds the text sent to Gemini. It holds the design choices only.
/// It never holds a name, phone number or email (PDPA, NFR-AI-04).
String buildPricePrompt(PriceRequest r) {
  return '''
You help a small nail salon in Kuching, Malaysia give a guide price.

Service: ${r.serviceName}
Base price: RM ${r.basePrice.toStringAsFixed(2)}
Style: ${r.style ?? 'none'}
Colour: ${r.colour ?? 'none'}
Shape: ${r.shape ?? 'none'}
Notes: ${r.notes ?? 'none'}

Rules:
- Prices are in RM.
- "min" must not be below the base price.
- "max" must not be above the base price + ${kMaxPriceExtra.toInt()}.
- "note" is one short sentence (under 20 words) about what changes the price.
- Do not include any personal information.

Return ONLY valid JSON, with no markdown fences, in this form:
{"min": number, "max": number, "note": "text"}
''';
}

/// Reads the Gemini reply and returns a price range.
/// The range is kept between the base price and base price + RM 60.
/// Throws [AiException] if the reply is not understood.
PriceEstimate parsePriceReply(String text, double base) {
  try {
    final cleaned = text
        .trim()
        .replaceAll(RegExp(r'^```(?:json)?\s*|\s*```$'), '');
    final json = jsonDecode(cleaned) as Map<String, dynamic>;

    final top = base + kMaxPriceExtra;
    var min = (json['min'] as num).toDouble().clamp(base, top).toDouble();
    var max = (json['max'] as num).toDouble().clamp(base, top).toDouble();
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
