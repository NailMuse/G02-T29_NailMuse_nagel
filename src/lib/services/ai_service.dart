// src/lib/services/ai_service.dart
// AiService is the ONLY place that talks to the AI (FR-08, FR-09, FR-10).
// Screens call this class. They never call the AI API directly.
// SDS: Section 3.3 (AiService base wrapper, FR-09).

import '../models/design_request.dart';
import '../models/design_recommendation.dart';

/// Thrown when the AI cannot give an answer
/// (no key, no internet, timeout, server error or a reply we cannot read).
class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => 'AiException: $message';
}

/// What the AI needs to estimate a price. It has no personal data.
class PriceRequest {
  const PriceRequest({
    required this.serviceName,
    required this.basePrice,
    this.style,
    this.colour,
    this.shape,
    this.notes,
  });

  final String serviceName;

  /// Price from the service list (FR-04), in RM.
  final double basePrice;

  /// Design choices (FR-05).
  final String? style;
  final String? colour;
  final String? shape;
  final String? notes;
}

/// A price range in RM. The owner confirms the final price.
class PriceEstimate {
  const PriceEstimate({
    required this.min,
    required this.max,
    this.note = '',
  });

  final double min;
  final double max;
  final String note;
}

/// The contract used by the screens.
/// It is an abstract class so tests can use [FakeAiService].
abstract class AiService {
  /// FR-09: Returns a price range.
  Future<PriceEstimate> estimatePrice(
    PriceRequest request,
  );

  /// FR-08: Returns nail design recommendations.
  Future<List<DesignRecommendation>>
      generateDesignRecommendations(
    DesignRequest request,
  );

  /// FR-10: Returns an AI-generated FAQ response.
  Future<String> sendChatMessage(
    String message,
  );
}

/// A fake AI for tests and demos. It never uses the internet.
class FakeAiService implements AiService {
  FakeAiService({
    this.result,
    this.error,
  });

  final PriceEstimate? result;
  final AiException? error;

  @override
  Future<PriceEstimate> estimatePrice(
    PriceRequest request,
  ) async {
    final failure = error;

    if (failure != null) {
      throw failure;
    }

    return result ??
        PriceEstimate(
          min: request.basePrice,
          max: request.basePrice + 10,
        );
  }

  @override
  Future<List<DesignRecommendation>>
  generateDesignRecommendations(
    DesignRequest request,
  ) async {
    await Future.delayed(
      const Duration(seconds: 2),
    );

    final colour = request.colour;
    final style = request.style;
    final shape = request.shape;

    return [
      DesignRecommendation(
        title: '$colour $style Design',
        description:
            'Recommended $style style with a $shape nail shape in $colour colour.',
      ),
      DesignRecommendation(
        title: 'Elegant $colour Look',
        description:
            'A sophisticated $style design suitable for special occasions.',
      ),
      DesignRecommendation(
        title: '$shape Glam Collection',
        description:
            'A trendy design matching your selected shape and style.',
      ),
    ];
  }

  @override
  Future<String> sendChatMessage(
    String message,
  ) async {
    await Future.delayed(
      const Duration(seconds: 2),
    );

    final question = message.toLowerCase();

    if (question.contains('hour') ||
        question.contains('open')) {
      return 'Our operating hours depend on the available '
          'appointment slots. Please check the booking calendar.';
    }

    if (question.contains('deposit')) {
      return 'A minimum 20% deposit is required. '
          'Payments are made through external bank transfer or QR.';
    }

    if (question.contains('cancel')) {
      return 'Cancellations made less than 48 hours before '
          'the appointment will result in deposit forfeiture.';
    }

    if (question.contains('location')) {
      return 'Nägel is located in Batu Kawa, Kuching, Sarawak.';
    }

    if (question.contains('hygiene')) {
      return 'Please contact the salon owner for details '
          'about hygiene and sanitisation procedures.';
    }

    return 'Please contact the salon owner for '
        'more information about your enquiry.';
  }
}
