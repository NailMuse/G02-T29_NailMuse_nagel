// src/test/unit/ai_service_mock_test.dart
// mocktail stub for AiService (Day 4 task). Shows how a screen or provider
// can be tested with a stubbed AI, without internet and without a key.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:src/services/ai_service.dart';

class MockAiService extends Mock implements AiService {}

const request = PriceRequest(
  serviceName: 'Classic gel manicure, plain',
  basePrice: 58.0,
);

void main() {
  setUpAll(() {
    registerFallbackValue(request);
  });

  test('stub returns a price range', () async {
    final ai = MockAiService();
    when(() => ai.estimatePrice(any())).thenAnswer(
      (_) async => const PriceEstimate(min: 60, max: 75),
    );

    final result = await ai.estimatePrice(request);

    expect(result.min, 60);
    expect(result.max, 75);
    verify(() => ai.estimatePrice(request)).called(1);
  });

  test('stub can simulate an AI failure', () async {
    final ai = MockAiService();
    when(() => ai.estimatePrice(any())).thenAnswer(
      (_) async => throw const AiException('timeout'),
    );

    expect(ai.estimatePrice(request), throwsA(isA<AiException>()));
  });
}
