import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:src/features/design_preferences/screens/my_design_screen.dart';
import 'package:src/features/design_preferences/providers/design_preferences_provider.dart';
import 'package:src/models/design_request.dart';
import 'package:src/models/design_recommendation.dart';
import 'package:src/services/ai_service.dart';

class ScreenTestAiService implements AiService {
  @override
  Future<List<DesignRecommendation>> generateDesignRecommendations(
    DesignRequest request,
  ) async {
    return const [
      DesignRecommendation(
        title: 'Pink French Nails',
        description: 'Elegant pink French nail design.',
      ),
      DesignRecommendation(
        title: 'Almond Glitter Nails',
        description: 'Glitter design with almond shape.',
      ),
    ];
  }

  @override
  Future<PriceEstimate> estimatePrice(PriceRequest request) async {
    return PriceEstimate(
      min: request.basePrice,
      max: request.basePrice + 10,
    );
  }

  @override
  Future<String> sendChatMessage(String message) async {
    return 'Test response';
  }
}

void main() {
  late DesignPreferencesProvider provider;
  late ScreenTestAiService aiService;

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<DesignPreferencesProvider>.value(
            value: provider,
          ),
          Provider<AiService>.value(value: aiService),
        ],
        child: const MaterialApp(
          home: MyDesignScreen(),
        ),
      ),
    );

    await tester.pump();
  }

  Future<void> tapOption(
    WidgetTester tester,
    String option,
  ) async {
    final finder = find.text(option);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pump();
  }

  setUp(() {
    provider = DesignPreferencesProvider();
    aiService = ScreenTestAiService();
  });

  group('MyDesignScreen rendering', () {
    testWidgets('displays My Design screen title', (tester) async {
      await pumpScreen(tester);

      expect(find.text('My Design'), findsOneWidget);
    });

    testWidgets('displays colour, style and shape sections',
        (tester) async {
      await pumpScreen(tester);

      expect(find.text('Colour'), findsOneWidget);
      expect(find.text('Style'), findsOneWidget);
      expect(find.text('Shape'), findsOneWidget);
    });

    testWidgets('displays reference photo section', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Reference photo (Optional)'), findsOneWidget);
      expect(find.text('+ Add photo'), findsOneWidget);
    });

    testWidgets('displays AI and confirmation buttons', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Suggest Design (AI)'), findsOneWidget);
      expect(find.text('Estimate price with AI'), findsOneWidget);
      expect(find.text('Next: Confirm'), findsOneWidget);
    });

    testWidgets('displays bottom navigation destinations',
        (tester) async {
      await pumpScreen(tester);

      expect(find.text('Book Now'), findsOneWidget);
      expect(find.text('My Slot'), findsOneWidget);
      expect(find.text('Nail Muse AI'), findsOneWidget);
    });
  });

  group('Design selection interactions', () {
    testWidgets('selecting a colour updates provider', (tester) async {
      await pumpScreen(tester);

      await tapOption(tester, 'Pink');

      expect(provider.selectedColour, 'Pink');
    });

    testWidgets('selecting a style updates provider', (tester) async {
      await pumpScreen(tester);

      await tapOption(tester, 'French');

      expect(provider.selectedStyle, 'French');
    });

    testWidgets('selecting a shape updates provider', (tester) async {
      await pumpScreen(tester);

      await tapOption(tester, 'Almond');

      expect(provider.selectedShape, 'Almond');
    });

    testWidgets('selecting Other displays custom colour field',
        (tester) async {
      await pumpScreen(tester);

      await tapOption(tester, 'Other');

      expect(
        find.byType(TextFormField),
        findsOneWidget,
      );
      expect(
        find.text('Type the colour you want (for example: lilac)'),
        findsOneWidget,
      );
    });

    testWidgets('entering custom colour updates provider',
        (tester) async {
      await pumpScreen(tester);

      await tapOption(tester, 'Other');

      final field = find.byType(TextFormField);
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Lavender');
      await tester.pump();

      expect(provider.otherColour, 'Lavender');
      expect(provider.colourForBooking, 'Other: Lavender');
    });
  });

  group('Reference photo interactions', () {
    testWidgets('opens reference photo options', (tester) async {
      await pumpScreen(tester);

      final addPhoto = find.text('+ Add photo');
      await tester.ensureVisible(addPhoto);
      await tester.tap(addPhoto);
      await tester.pumpAndSettle();

      expect(find.text('Add reference photo (demo)'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);
      expect(find.text('Take a photo'), findsOneWidget);
    });

    testWidgets('choosing gallery stores a demo filename',
        (tester) async {
      await pumpScreen(tester);

      final addPhoto = find.text('+ Add photo');
      await tester.ensureVisible(addPhoto);
      await tester.tap(addPhoto);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(provider.referenceImageUrl, startsWith('photo_'));
      expect(provider.referenceImageUrl, endsWith('.jpg'));
      expect(
        find.textContaining('Photo attached: photo_'),
        findsOneWidget,
      );
    });

    testWidgets('remove photo clears the reference image',
        (tester) async {
      provider.updateReferenceImageUrl('photo_test.jpg');

      await pumpScreen(tester);

      final removeButton = find.text('Remove photo');
      await tester.ensureVisible(removeButton);
      await tester.tap(removeButton);
      await tester.pump();

      expect(provider.referenceImageUrl, '');
      expect(find.text('+ Add photo'), findsOneWidget);
    });
  });

  group('AI recommendation interactions', () {
    testWidgets('shows validation error when preferences are incomplete',
        (tester) async {
      await pumpScreen(tester);

      final button = find.text('Suggest Design (AI)');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select colour, style and shape first.'),
        findsOneWidget,
      );
    });

    testWidgets('displays AI recommendations after valid selections',
        (tester) async {
      await pumpScreen(tester);

      await tapOption(tester, 'Pink');
      await tapOption(tester, 'French');
      await tapOption(tester, 'Almond');

      final button = find.text('Suggest Design (AI)');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Pink French Nails'), findsOneWidget);
      expect(find.text('Almond Glitter Nails'), findsOneWidget);
      expect(
        find.text('Elegant pink French nail design.'),
        findsOneWidget,
      );
    });

    testWidgets('recommendation error disappears after valid generation',
        (tester) async {
      await pumpScreen(tester);

      // First trigger validation error.
      var button = find.text('Suggest Design (AI)');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select colour, style and shape first.'),
        findsOneWidget,
      );

      // Make all required selections.
      await tapOption(tester, 'Pink');
      await tapOption(tester, 'French');
      await tapOption(tester, 'Almond');

      button = find.text('Suggest Design (AI)');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select colour, style and shape first.'),
        findsNothing,
      );
      expect(find.text('Pink French Nails'), findsOneWidget);
    });
  });
}
