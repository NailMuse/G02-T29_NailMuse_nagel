// src/test/widget/price_estimate_screen_test.dart
// FR-09 widget tests: loading, result and offline states.
// A fake AI is used, so no internet and no key are needed.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:src/features/ai_assistant/screens/price_estimate_screen.dart';
import 'package:src/features/booking/providers/booking_provider.dart';
import 'package:src/features/design_preferences/providers/design_preferences_provider.dart';
import 'package:src/models/service_model.dart';
import 'package:src/models/design_request.dart';
import 'package:src/models/design_recommendation.dart';
import 'package:src/services/ai_service.dart';

/// An AI that answers only when the test says so.
class _SlowAi implements AiService {
  final Completer<PriceEstimate> completer =
      Completer<PriceEstimate>();

  @override
  Future<PriceEstimate> estimatePrice(
    PriceRequest request,
  ) =>
      completer.future;

  @override
  Future<List<DesignRecommendation>>
      generateDesignRecommendations(
    DesignRequest request,
  ) async {
    return const [];
  }

  @override
  Future<String> sendChatMessage(String message) async {
    return 'Mock FAQ response';
  }
}

const _service = ServiceModel(
  serviceId: 'SRV-002',
  serviceName: 'Cat-eye or glazed',
  serviceDescription: 'Gel manicure with a cat-eye or glazed finish.',
  servicePrice: 68.0,
  serviceDurationMins: 75,
  serviceCategory: 'gel',
);

Widget buildApp(AiService ai, {bool withService = true}) {
  final booking = BookingProvider();
  if (withService) booking.selectService(_service);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<BookingProvider>.value(value: booking),
      ChangeNotifierProvider<DesignPreferencesProvider>(
        create: (_) => DesignPreferencesProvider(),
      ),
      Provider<AiService>.value(value: ai),
    ],
    child: const MaterialApp(home: PriceEstimateScreen()),
  );
}

void main() {
  testWidgets('shows the service name and base price', (tester) async {
    await tester.pumpWidget(buildApp(FakeAiService()));

    expect(find.text('Cat-eye or glazed'), findsOneWidget);
    expect(find.text('Base price: RM 68.00'), findsOneWidget);
  });

  testWidgets('asks the customer to choose a service first', (tester) async {
    await tester.pumpWidget(buildApp(FakeAiService(), withService: false));

    expect(find.text('Please choose a service first.'), findsOneWidget);
  });

  testWidgets('shows loading, then the price range', (tester) async {
    final ai = _SlowAi();
    await tester.pumpWidget(buildApp(ai));

    await tester.tap(find.text('Estimate price with AI'));
    await tester.pump();
    expect(find.text('Asking the AI...'), findsOneWidget);

    ai.completer.complete(const PriceEstimate(min: 70, max: 90));
    await tester.pump();
    await tester.pump();

    expect(find.text('RM 70.00 - RM 90.00'), findsOneWidget);
    expect(find.text('Asking the AI...'), findsNothing);
  });

  testWidgets('shows the offline message and base price on error',
      (tester) async {
    final ai = FakeAiService(error: const AiException('offline'));
    await tester.pumpWidget(buildApp(ai));

    await tester.tap(find.text('Estimate price with AI'));
    await tester.pumpAndSettle();

    expect(find.text('AI is offline. Showing the base price.'), findsOneWidget);
    expect(find.text('RM 68.00'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
