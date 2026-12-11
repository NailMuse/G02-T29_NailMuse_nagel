import 'package:flutter/foundation.dart';
import '../../../models/design_request.dart';
import '../../../models/design_recommendation.dart';
import '../../../services/ai_service.dart';

class DesignPreferencesProvider extends ChangeNotifier {
  String? _selectedStyle;
  String? _selectedColour;
  String? _selectedShape;

  String _otherColour = '';
  String _designNotes = '';
  String _referenceImageUrl = '';
  List<DesignRecommendation> _recommendations = [];
  bool _isLoadingRecommendations = false;
  String? _recommendationError;

  String? get selectedStyle => _selectedStyle;
  String? get selectedColour => _selectedColour;
  String? get selectedShape => _selectedShape;

  String get otherColour => _otherColour;

  /// The colour text to save with the booking.
  /// When the customer picked "Other", this is the colour they typed.
  String? get colourForBooking {
    if (_selectedColour == 'Other' && _otherColour.trim().isNotEmpty) {
      return 'Other: ${_otherColour.trim()}';
    }
    return _selectedColour;
  }

  String get designNotes => _designNotes;
  String get referenceImageUrl => _referenceImageUrl;
  List<DesignRecommendation> get recommendations => _recommendations;
  bool get isLoadingRecommendations => _isLoadingRecommendations;
  String? get recommendationError => _recommendationError;

  final List<String> styles = [
    'Plain',
    'French',
    'Glitter',
  ];

  final List<String> colours = [
    'Nude',
    'Pink',
    'Red',
    'White',
    'Black',
    'Blue',
    'Purple',
    'Other',
  ];

  final List<String> shapes = [
    'Almond',
    'Square',
    'Round',
  ];

  void selectStyle(String style) {
    _selectedStyle = style;
    notifyListeners();
  }

  void selectColour(String colour) {
    _selectedColour = colour;
    notifyListeners();
  }

  void updateOtherColour(String colour) {
    _otherColour = colour;
    notifyListeners();
  }

  void selectShape(String shape) {
    _selectedShape = shape;
    notifyListeners();
  }

  void updateNotes(String notes) {
    _designNotes = notes;
    notifyListeners();
  }

  void updateReferenceImageUrl(String url) {
    _referenceImageUrl = url;
    notifyListeners();
  }

  Future<void> suggestDesigns(
    AiService aiService,
  ) async {
    if (_selectedColour == null ||
        _selectedStyle == null ||
        _selectedShape == null) {
      _recommendationError =
          'Please select colour, style and shape first.';
      notifyListeners();
      return;
    }

    _isLoadingRecommendations = true;
    _recommendationError = null;

    notifyListeners();

    try {
      _recommendations =
          await aiService.generateDesignRecommendations(
        DesignRequest(
          colour: colourForBooking ?? '',
          style: _selectedStyle!,
          shape: _selectedShape!,
          referenceImageUrl:
              _referenceImageUrl.isEmpty
                  ? null
                  : _referenceImageUrl,
        ),
      );
    } catch (e) {
      _recommendationError = e.toString();
    } finally {
      _isLoadingRecommendations = false;
      notifyListeners();
    }
  }

  void clearPreferences() {
    _selectedStyle = null;
    _selectedColour = null;
    _selectedShape = null;

    _otherColour = '';
    _designNotes = '';
    _referenceImageUrl = '';

    _recommendations = [];
    _isLoadingRecommendations = false;
    _recommendationError = null;

    notifyListeners();
  }
}