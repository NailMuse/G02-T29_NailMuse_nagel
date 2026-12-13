// src/test/unit/openai_service_test.dart
// FR-09 unit tests for OpenAiService. No internet is used (MockClient).

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:src/services/ai_service.dart';
import 'package:src/services/openai_service.dart';

const request = PriceRequest(
  serviceName: 'Cat-eye or glazed',
  basePrice: 68.0,
  style: 'French',
  colour: 'Pink',
  shape: 'Almond',
  notes: '',
);

http.Response reply(String content) => http.Response(
      jsonEncode({
        'choices': [
          {
            'message': {'content': content},
          },
        ],
      }),
      200,
    );

OpenAiService build(
  MockClient client, {
  String key = 'test-key',
  Duration timeout = const Duration(seconds: 2),
}) {
  return OpenAiService(
    client: client,
    apiKey: key,
    model: 'test-model',
    timeout: timeout,
    retryDelay: Duration.zero,
  );
}

void main() {
  group('OpenAiService.estimatePrice (FR-09)', () {
    test('valid reply gives a price range', () async {
      final service = build(
        MockClient((_) async => reply('{"min": 70, "max": 90, "note": "ok"}')),
      );
      final result = await service.estimatePrice(request);
      expect(result.min, 70);
      expect(result.max, 90);
    });

    test('range outside the limit is clamped', () async {
      final service = build(
        MockClient((_) async => reply('{"min": 10, "max": 500}')),
      );
      final result = await service.estimatePrice(request);
      expect(result.min, 68);
      expect(result.max, 68 + OpenAiService.maxExtra);
    });

    test('HTTP 500 throws AiException', () async {
      final service = build(
        MockClient((_) async => http.Response('error', 500)),
      );
      expect(service.estimatePrice(request), throwsA(isA<AiException>()));
    });

    test('timeout throws AiException', () async {
      final service = build(
        MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return reply('{"min": 70, "max": 90}');
        }),
        timeout: const Duration(milliseconds: 50),
      );
      expect(service.estimatePrice(request), throwsA(isA<AiException>()));
    });

    test('missing key throws AiException and makes no call', () async {
      var calls = 0;
      final service = build(
        MockClient((_) async {
          calls++;
          return reply('{"min": 70, "max": 90}');
        }),
        key: '',
      );
      await expectLater(
        service.estimatePrice(request),
        throwsA(isA<AiException>()),
      );
      expect(calls, 0);
    });

    test('reply that is not JSON throws AiException', () async {
      final service = build(MockClient((_) async => reply('hello')));
      expect(service.estimatePrice(request), throwsA(isA<AiException>()));
    });

    test('HTTP 429 is retried once', () async {
      var calls = 0;
      final service = build(
        MockClient((_) async {
          calls++;
          if (calls == 1) return http.Response('slow down', 429);
          return reply('{"min": 70, "max": 80}');
        }),
      );
      final result = await service.estimatePrice(request);
      expect(calls, 2);
      expect(result.max, 80);
    });
  });
}
