
import 'package:flutter/foundation.dart';

class AvailabilityProvider extends ChangeNotifier {
  DateTime? _selectedDate;
  String? _selectedTime;

  DateTime? get selectedDate => _selectedDate;
  String? get selectedTime => _selectedTime;

  // Default time slots for dates without custom availability.
  final List<String> _defaultTimeSlots = [
    '7:00 pm',
    '8:00 pm',
    '9:00 pm',
  ];

  // Stores different time slots for different dates.
  final Map<DateTime, List<String>> _dateAvailability = {};

  // Convert date into a date-only key.
  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  // Get available slots for the currently selected date.
  List<String> get availableTimeSlots {
    if (_selectedDate == null) return [];

    return getAvailableSlots(_selectedDate!);
  }

  bool get hasCompleteSelection =>
      _selectedDate != null && _selectedTime != null;

  // Get available slots for a particular date.
  List<String> getAvailableSlots(DateTime date) {
    final key = _dateOnly(date);

    return List.unmodifiable(
      _dateAvailability[key] ?? _defaultTimeSlots,
    );
  }

  // Add a new time slot.
  void addTimeSlot(DateTime date, String time) {
    final key = _dateOnly(date);

    final slots = _dateAvailability.putIfAbsent(
      key,
      () => List<String>.from(_defaultTimeSlots),
    );

    if (slots.contains(time)) return;

    slots.add(time);
    notifyListeners();
  }

  // Remove an existing time slot.
  void removeTimeSlot(DateTime date, String time) {
    final key = _dateOnly(date);

    final slots = _dateAvailability.putIfAbsent(
      key,
      () => List<String>.from(_defaultTimeSlots),
    );

    slots.remove(time);

    if (_selectedDate != null &&
        _dateOnly(_selectedDate!) == key &&
        _selectedTime == time) {
      _selectedTime = null;
    }

    notifyListeners();
  }

  // Save the owner's availability for a particular date.
  void setAvailableSlots(DateTime date, List<String> slots) {
    final key = _dateOnly(date);

    _dateAvailability[key] = List<String>.from(slots.toSet());

    if (_selectedDate != null &&
        _dateOnly(_selectedDate!) == key &&
        _selectedTime != null &&
        !_dateAvailability[key]!.contains(_selectedTime)) {
      _selectedTime = null;
    }

    notifyListeners();
  }

  // Select an appointment date.
  void selectDate(DateTime date) {
    _selectedDate = _dateOnly(date);
    _selectedTime = null;

    notifyListeners();
  }

  // Select an available appointment time.
  void selectTime(String time) {
    if (_selectedDate == null) return;

    if (!getAvailableSlots(_selectedDate!).contains(time)) {
      return;
    }

    _selectedTime = time;
    notifyListeners();
  }

  // Clear the customer's date and time selection.
  void clearSelection() {
    _selectedDate = null;
    _selectedTime = null;

    notifyListeners();
  }
}
