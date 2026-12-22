import 'package:flutter_test/flutter_test.dart';
import 'package:src/features/design_preferences/providers/design_preferences_provider.dart';
import 'package:src/models/design_request.dart';
import 'package:src/models/design_recommendation.dart';
import 'package:src/services/ai_service.dart';

class TestAiService implements AiService {
  List<DesignRecommendation> result = [];
  bool shouldThrow = false;
  DesignRequest? capturedRequest;
  int recommendationCalls = 0;

  @override
  Future<List<DesignRecommendation>> generateDesignRecommendations(
    DesignRequest request,
  ) async {
    recommendationCalls++;
    capturedRequest = request;

    if (shouldThrow) {
      throw const AiException('Test AI failure');
    }

    return result;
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
  late TestAiService aiService;

  setUp(() {
    provider = DesignPreferencesProvider();
    aiService = TestAiService();

    aiService.result = const [
      DesignRecommendation(
        title: 'Pink French Nails',
        description: 'Elegant pink French nail design.',
      ),
      DesignRecommendation(
        title: 'Glitter Almond Nails',
        description: 'Glitter design with almond shape.',
      ),
    ];
  });

  group('Initial state', () {
    test('all preferences are initially empty', () {
      expect(provider.selectedStyle, isNull);
      expect(provider.selectedColour, isNull);
      expect(provider.selectedShape, isNull);
      expect(provider.otherColour, '');
      expect(provider.designNotes, '');
      expect(provider.referenceImageUrl, '');
    });

    test('recommendation state is initially empty', () {
      expect(provider.recommendations, isEmpty);
      expect(provider.isLoadingRecommendations, false);
      expect(provider.recommendationError, isNull);
    });

    test('styles contains the expected options', () {
      expect(provider.styles, ['Plain', 'French', 'Glitter']);
    });

    test('colours contains the expected options', () {
      expect(provider.colours, [
        'Nude',
        'Pink',
        'Red',
        'White',
        'Black',
        'Blue',
        'Purple',
        'Other',
      ]);
    });

    test('shapes contains the expected options', () {
      expect(provider.shapes, ['Almond', 'Square', 'Round']);
    });
  });

  group('Design preference selection', () {
    test('selectStyle updates selected style', () {
      provider.selectStyle('French');

      expect(provider.selectedStyle, 'French');
    });

    test('selectColour updates selected colour', () {
      provider.selectColour('Pink');

      expect(provider.selectedColour, 'Pink');
    });

    test('selectShape updates selected shape', () {
      provider.selectShape('Almond');

      expect(provider.selectedShape, 'Almond');
    });

    test('updateOtherColour stores custom colour', () {
      provider.updateOtherColour('Lavender');

      expect(provider.otherColour, 'Lavender');
    });

    test('updateNotes stores design notes', () {
      provider.updateNotes('Add small floral patterns');

      expect(provider.designNotes, 'Add small floral patterns');
    });

    test('updateReferenceImageUrl stores image URL', () {
      provider.updateReferenceImageUrl('https://example.com/nails.png');

      expect(
        provider.referenceImageUrl,
        'https://example.com/nails.png',
      );
    });

    test('selecting a different style replaces previous selection', () {
      provider.selectStyle('Plain');
      provider.selectStyle('Glitter');

      expect(provider.selectedStyle, 'Glitter');
    });

    test('selecting a different colour replaces previous selection', () {
      provider.selectColour('Pink');
      provider.selectColour('Red');

      expect(provider.selectedColour, 'Red');
    });
  });

  group('Colour for booking', () {
    test('returns selected colour normally', () {
      provider.selectColour('Pink');

      expect(provider.colourForBooking, 'Pink');
    });

    test('returns null when no colour is selected', () {
      expect(provider.colourForBooking, isNull);
    });

    test('returns custom colour when Other is selected', () {
      provider.selectColour('Other');
      provider.updateOtherColour('Lavender');

      expect(provider.colourForBooking, 'Other: Lavender');
    });

    test('trims whitespace from custom colour', () {
      provider.selectColour('Other');
      provider.updateOtherColour('  Light Blue  ');

      expect(provider.colourForBooking, 'Other: Light Blue');
    });

    test('returns Other when custom colour is empty', () {
      provider.selectColour('Other');

      expect(provider.colourForBooking, 'Other');
    });

    test('returns Other when custom colour contains only spaces', () {
      provider.selectColour('Other');
      provider.updateOtherColour('   ');

      expect(provider.colourForBooking, 'Other');
    });
  });

  group('AI recommendation validation', () {
    test('does not call AI when colour is missing', () async {
      provider.selectStyle('French');
      provider.selectShape('Almond');

      await provider.suggestDesigns(aiService);

      expect(aiService.recommendationCalls, 0);
      expect(
        provider.recommendationError,
        'Please select colour, style and shape first.',
      );
      expect(provider.isLoadingRecommendations, false);
    });

    test('does not call AI when style is missing', () async {
      provider.selectColour('Pink');
      provider.selectShape('Almond');

      await provider.suggestDesigns(aiService);

      expect(aiService.recommendationCalls, 0);
      expect(provider.recommendationError, isNotNull);
    });

    test('does not call AI when shape is missing', () async {
      provider.selectColour('Pink');
      provider.selectStyle('French');

      await provider.suggestDesigns(aiService);

      expect(aiService.recommendationCalls, 0);
      expect(provider.recommendationError, isNotNull);
    });

    test('does not call AI when all selections are missing', () async {
      await provider.suggestDesigns(aiService);

      expect(aiService.recommendationCalls, 0);
      expect(provider.recommendationError, isNotNull);
    });
  });

  group('AI recommendation generation', () {
    void selectAllPreferences() {
      provider.selectColour('Pink');
      provider.selectStyle('French');
      provider.selectShape('Almond');
    }

    test('generates recommendations successfully', () async {
      selectAllPreferences();

      await provider.suggestDesigns(aiService);

      expect(provider.recommendations, hasLength(2));
      expect(provider.recommendations.first.title, 'Pink French Nails');
      expect(provider.recommendationError, isNull);
      expect(provider.isLoadingRecommendations, false);
    });

    test('passes selected preferences to AI service', () async {
      selectAllPreferences();

      await provider.suggestDesigns(aiService);

      expect(aiService.capturedRequest, isNotNull);
      expect(aiService.capturedRequest!.colour, 'Pink');
      expect(aiService.capturedRequest!.style, 'French');
      expect(aiService.capturedRequest!.shape, 'Almond');
    });

    test('passes null reference URL when none is provided', () async {
      selectAllPreferences();

      await provider.suggestDesigns(aiService);

      expect(
        aiService.capturedRequest!.referenceImageUrl,
        isNull,
      );
    });

    test('passes reference image URL to AI service', () async {
      selectAllPreferences();
      provider.updateReferenceImageUrl('https://example.com/design.png');

      await provider.suggestDesigns(aiService);

      expect(
        aiService.capturedRequest!.referenceImageUrl,
        'https://example.com/design.png',
      );
    });

    test('passes custom colour to AI service when Other is selected',
        () async {
      provider.selectColour('Other');
      provider.updateOtherColour('Lavender');
      provider.selectStyle('Glitter');
      provider.selectShape('Square');

      await provider.suggestDesigns(aiService);

      expect(
        aiService.capturedRequest!.colour,
        'Other: Lavender',
      );
    });

    test('clears previous error before generating recommendations',
        () async {
      provider.selectColour('Pink');
      provider.selectStyle('French');
      provider.selectShape('Almond');

      // First produce a validation error.
      provider.clearPreferences();
      await provider.suggestDesigns(aiService);

      expect(provider.recommendationError, isNotNull);

      // Complete the selections and try again.
      selectAllPreferences();
      await provider.suggestDesigns(aiService);

      expect(provider.recommendationError, isNull);
      expect(provider.recommendations, hasLength(2));
    });

    test('handles AI service exception', () async {
      selectAllPreferences();
      aiService.shouldThrow = true;

      await provider.suggestDesigns(aiService);

      expect(
        provider.recommendationError,
        contains('Test AI failure'),
      );
      expect(provider.isLoadingRecommendations, false);
    });

    test('resets loading state after successful generation', () async {
      selectAllPreferences();

      await provider.suggestDesigns(aiService);

      expect(provider.isLoadingRecommendations, false);
    });

    test('resets loading state after AI exception', () async {
      selectAllPreferences();
      aiService.shouldThrow = true;

      await provider.suggestDesigns(aiService);

      expect(provider.isLoadingRecommendations, false);
    });

    test('replaces previous recommendations with new results', () async {
      selectAllPreferences();

      await provider.suggestDesigns(aiService);
      expect(provider.recommendations, hasLength(2));

      aiService.result = const [
        DesignRecommendation(
          title: 'New Design',
          description: 'Updated recommendation.',
        ),
      ];

      await provider.suggestDesigns(aiService);

      expect(provider.recommendations, hasLength(1));
      expect(provider.recommendations.first.title, 'New Design');
    });
  });

  group('Clear preferences', () {
    test('clears all selected preferences', () {
      provider.selectStyle('French');
      provider.selectColour('Pink');
      provider.selectShape('Almond');

      provider.clearPreferences();

      expect(provider.selectedStyle, isNull);
      expect(provider.selectedColour, isNull);
      expect(provider.selectedShape, isNull);
    });

    test('clears custom colour, notes and reference image', () {
      provider.selectColour('Other');
      provider.updateOtherColour('Lavender');
      provider.updateNotes('Floral design');
      provider.updateReferenceImageUrl('https://example.com/image.png');

      provider.clearPreferences();

      expect(provider.otherColour, '');
      expect(provider.designNotes, '');
      expect(provider.referenceImageUrl, '');
      expect(provider.colourForBooking, isNull);
    });

    test('clears recommendations and error state', () async {
      provider.selectColour('Pink');
      provider.selectStyle('French');
      provider.selectShape('Almond');

      await provider.suggestDesigns(aiService);
      expect(provider.recommendations, isNotEmpty);

      provider.clearPreferences();

      expect(provider.recommendations, isEmpty);
      expect(provider.recommendationError, isNull);
      expect(provider.isLoadingRecommendations, false);
    });
  });

  group('Change notifications', () {
    test('selectStyle notifies listeners', () {
      var count = 0;
      provider.addListener(() => count++);

      provider.selectStyle('French');

      expect(count, 1);
    });

    test('selectColour notifies listeners', () {
      var count = 0;
      provider.addListener(() => count++);

      provider.selectColour('Pink');

      expect(count, 1);
    });

    test('selectShape notifies listeners', () {
      var count = 0;
      provider.addListener(() => count++);

      provider.selectShape('Almond');

      expect(count, 1);
    });

    test('updateOtherColour notifies listeners', () {
      var count = 0;
      provider.addListener(() => count++);

      provider.updateOtherColour('Lavender');

      expect(count, 1);
    });

    test('updateNotes notifies listeners', () {
      var count = 0;
      provider.addListener(() => count++);

      provider.updateNotes('Floral design');

      expect(count, 1);
    });

    test('updateReferenceImageUrl notifies listeners', () {
      var count = 0;
      provider.addListener(() => count++);

      provider.updateReferenceImageUrl('https://example.com/image.png');

      expect(count, 1);
    });

    test('clearPreferences notifies listeners', () {
      var count = 0;
      provider.addListener(() => count++);

      provider.clearPreferences();

      expect(count, 1);
    });
  });
}
