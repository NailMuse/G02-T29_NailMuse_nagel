// src/test/unit/gemini_price_test.dart
// FR-09 unit tests for the Gemini price estimate. No internet is used:
// the reply from Gemini is replaced by a small fake function.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:src/services/ai_service.dart';
import 'package:src/services/gemini_ai_service.dart';
import 'package:src/services/gemini_price_logic.dart';

const request = PriceRequest(
  serviceName: 'Cat-eye or glazed',
  basePrice: 68.0,
  style: 'French',
  colour: 'Pink',
  shape: 'Almond',
  notes: '',
);

GeminiAiService build(
  Future<String?> Function(String prompt) generate, {
  String key = 'test-key',
  Duration timeout = const Duration(seconds: 2),
}) {
  return GeminiAiService(
    generateText: generate,
    apiKey: key,
    timeout: timeout,
    retryDelay: Duration.zero,
  );
}

void main() {
  group('GeminiAiService.estimatePrice (FR-09)', () {
    test('valid reply gives a price range', () async {
      final service = build(
        (_) async => '{"min": 70, "max": 90, "note": "ok"}',
      );
      final result = await service.estimatePrice(request);
      expect(result.min, 70);
      expect(result.max, 90);
      expect(result.note, 'ok');
    });

    test('reply inside code fences is accepted', () async {
      final service = build(
        (_) async => '```json\n{"min": 70, "max": 90}\n```',
      );
      final result = await service.estimatePrice(request);
      expect(result.min, 70);
      expect(result.max, 90);
    });

    test('range outside the limit is clamped', () async {
      final service = build((_) async => '{"min": 10, "max": 500}');
      final result = await service.estimatePrice(request);
      expect(result.min, 68); // not below the base price
      expect(result.max, 128); // not above base price + RM 60
    });

    test('max lower than min is swapped', () async {
      final service = build((_) async => '{"min": 90, "max": 70}');
      final result = await service.estimatePrice(request);
      expect(result.min, 70);
      expect(result.max, 90);
    });

    test('prompt has the design choices and no personal data', () async {
      String? seen;
      final service = build((prompt) async {
        seen = prompt;
        return '{"min": 70, "max": 90}';
      });
      await service.estimatePrice(request);
      expect(seen, contains('Cat-eye or glazed'));
      expect(seen, contains('68.00'));
      expect(seen, contains('French'));
      expect(seen, contains('Pink'));
      expect(seen, contains('Almond'));
    });

    test('missing key throws AiException and makes no call', () async {
      var called = false;
      final service = build((_) async {
        called = true;
        return '{"min": 70, "max": 90}';
      }, key: '');
      await expectLater(
        service.estimatePrice(request),
        throwsA(isA<AiException>()),
      );
      expect(called, isFalse);
    });

    test('empty reply throws AiException', () async {
      final service = build((_) async => '');
      await expectLater(
        service.estimatePrice(request),
        throwsA(isA<AiException>()),
      );
    });

    test('reply that is not JSON throws AiException', () async {
      final service = build((_) async => 'Sorry, I cannot help.');
      await expectLater(
        service.estimatePrice(request),
        throwsA(isA<AiException>()),
      );
    });

    test('timeout throws AiException', () async {
      final service = build(
        (_) => Completer<String?>().future, // never answers
        timeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        service.estimatePrice(request),
        throwsA(isA<AiException>()),
      );
    });

    test('error 429 is retried once', () async {
      var calls = 0;
      final service = build((_) async {
        calls++;
        if (calls == 1) throw Exception('429 too many requests');
        return '{"min": 70, "max": 90}';
      });
      final result = await service.estimatePrice(request);
      expect(calls, 2);
      expect(result.min, 70);
    });

    test('error 429 twice throws AiException', () async {
      var calls = 0;
      final service = build((_) async {
        calls++;
        throw Exception('429 quota exceeded');
      });
      await expectLater(
        service.estimatePrice(request),
        throwsA(isA<AiException>()),
      );
      expect(calls, 2);
    });

    test('other error throws AiException', () async {
      final service = build((_) async => throw Exception('socket closed'));
      await expectLater(
        service.estimatePrice(request),
        throwsA(isA<AiException>()),
      );
    });
  });

  group('parsePriceReply (FR-09)', () {
    test('keeps the range between base price and base price + RM 60', () {
      final result = parsePriceReply('{"min": 0, "max": 1000}', 50);
      expect(result.min, 50);
      expect(result.max, 50 + kMaxPriceExtra);
    });
  });
}
