import 'package:flutter_test/flutter_test.dart';
import 'package:src/features/availability/providers/availability_provider.dart';

void main() {
  late AvailabilityProvider provider;

  // 23 December 2026 is Wednesday.
  final weekday = DateTime(2026, 12, 23);

  // 26 December 2026 is Saturday.
  final weekend = DateTime(2026, 12, 26);

  setUp(() {
    provider = AvailabilityProvider();
  });

  group('ClosedPeriod', () {
    test('contains its start date', () {
      final period = ClosedPeriod(
        start: DateTime(2026, 12, 24),
        end: DateTime(2026, 12, 27),
        reason: 'Holiday',
      );

      expect(period.contains(DateTime(2026, 12, 24)), true);
    });

    test('contains its end date', () {
      final period = ClosedPeriod(
        start: DateTime(2026, 12, 24),
        end: DateTime(2026, 12, 27),
        reason: 'Holiday',
      );

      expect(period.contains(DateTime(2026, 12, 27)), true);
    });

    test('contains dates between start and end', () {
      final period = ClosedPeriod(
        start: DateTime(2026, 12, 24),
        end: DateTime(2026, 12, 27),
        reason: 'Holiday',
      );

      expect(period.contains(DateTime(2026, 12, 25)), true);
    });

    test('does not contain a date before the period', () {
      final period = ClosedPeriod(
        start: DateTime(2026, 12, 24),
        end: DateTime(2026, 12, 27),
        reason: 'Holiday',
      );

      expect(period.contains(DateTime(2026, 12, 23)), false);
    });

    test('does not contain a date after the period', () {
      final period = ClosedPeriod(
        start: DateTime(2026, 12, 24),
        end: DateTime(2026, 12, 27),
        reason: 'Holiday',
      );

      expect(period.contains(DateTime(2026, 12, 28)), false);
    });

    test('ignores the time component when checking dates', () {
      final period = ClosedPeriod(
        start: DateTime(2026, 12, 24),
        end: DateTime(2026, 12, 24),
        reason: 'Holiday',
      );

      expect(period.contains(DateTime(2026, 12, 24, 23, 59)), true);
    });
  });

  group('Time slots', () {
    test('returns weekday slots for Monday to Friday', () {
      final slots = AvailabilityProvider.slotsFor(weekday);

      expect(slots, ['7:00 pm', '8:00 pm', '9:00 pm']);
    });

    test('returns weekend slots for Saturday', () {
      final slots = AvailabilityProvider.slotsFor(weekend);

      expect(slots, hasLength(9));
      expect(slots.first, '10:00 am');
      expect(slots.last, '6:00 pm');
    });

    test('returns weekend slots for Sunday', () {
      final sunday = DateTime(2026, 12, 27);

      expect(
        AvailabilityProvider.slotsFor(sunday),
        AvailabilityProvider.slotsFor(weekend),
      );
    });

    test('returns weekday slots when date is null', () {
      expect(
        AvailabilityProvider.slotsFor(null),
        ['7:00 pm', '8:00 pm', '9:00 pm'],
      );
    });

    test('availableTimeSlots defaults to weekday slots', () {
      expect(provider.availableTimeSlots, ['7:00 pm', '8:00 pm', '9:00 pm']);
    });
  });

  group('Day availability', () {
    test('all weekdays are open by default', () {
      for (var day = DateTime.monday; day <= DateTime.sunday; day++) {
        expect(provider.isDayOpen(day), true);
      }
    });

    test('setDayOpen closes a weekday', () {
      provider.setDayOpen(DateTime.wednesday, false);

      expect(provider.isDayOpen(DateTime.wednesday), false);
    });

    test('setDayOpen reopens a previously closed weekday', () {
      provider.setDayOpen(DateTime.wednesday, false);
      provider.setDayOpen(DateTime.wednesday, true);

      expect(provider.isDayOpen(DateTime.wednesday), true);
    });

    test('isDateOpen returns false for a closed weekday', () {
      provider.setDayOpen(DateTime.wednesday, false);

      expect(provider.isDateOpen(weekday), false);
    });

    test('isDateOpen returns true for an open date', () {
      expect(provider.isDateOpen(weekday), true);
    });
  });

  group('Closed periods', () {
    test('addClosedPeriod stores a closed period', () {
      provider.addClosedPeriod(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 26),
        'Christmas holiday',
      );

      expect(provider.closedPeriods, hasLength(1));
      expect(provider.closedPeriods.first.reason, 'Christmas holiday');
    });

    test('addClosedPeriod trims the reason', () {
      provider.addClosedPeriod(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 26),
        '  Christmas holiday  ',
      );

      expect(provider.closedPeriods.first.reason, 'Christmas holiday');
    });

    test('addClosedPeriod normalizes start and end dates', () {
      provider.addClosedPeriod(
        DateTime(2026, 12, 24, 15, 30),
        DateTime(2026, 12, 26, 18, 45),
        'Holiday',
      );

      expect(
        provider.closedPeriods.first.start,
        DateTime(2026, 12, 24),
      );
      expect(
        provider.closedPeriods.first.end,
        DateTime(2026, 12, 26),
      );
    });

    test('isDateOpen returns false inside a closed period', () {
      provider.addClosedPeriod(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 26),
        'Holiday',
      );

      expect(provider.isDateOpen(DateTime(2026, 12, 25)), false);
    });

    test('isDateOpen returns true outside a closed period', () {
      provider.addClosedPeriod(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 26),
        'Holiday',
      );

      expect(provider.isDateOpen(DateTime(2026, 12, 27)), true);
    });

    test('removeClosedPeriod removes an existing period', () {
      provider.addClosedPeriod(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 26),
        'Holiday',
      );

      provider.removeClosedPeriod(0);

      expect(provider.closedPeriods, isEmpty);
    });

    test('removeClosedPeriod ignores an invalid index', () {
      provider.addClosedPeriod(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 26),
        'Holiday',
      );

      provider.removeClosedPeriod(5);

      expect(provider.closedPeriods, hasLength(1));
    });

    test('closedPeriods cannot be modified externally', () {
      expect(
        () => provider.closedPeriods.add(
          ClosedPeriod(
            start: weekday,
            end: weekday,
            reason: 'Invalid external update',
          ),
        ),
        throwsUnsupportedError,
      );
    });
  });

  group('Date and time selection', () {
    test('selectDate stores the selected date', () {
      provider.selectDate(weekday);

      expect(provider.selectedDate, weekday);
    });

    test('selectDate removes the time component', () {
      provider.selectDate(DateTime(2026, 12, 23, 15, 45));

      expect(provider.selectedDate, weekday);
    });

    test('selectDate resets previously selected time', () {
      provider.selectDate(weekend);
      provider.selectTime('10:00 am');

      provider.selectDate(weekday);

      expect(provider.selectedTime, isNull);
    });

    test('selectTime accepts a valid time slot', () {
      provider.selectDate(weekend);
      provider.selectTime('10:00 am');

      expect(provider.selectedTime, '10:00 am');
    });

    test('selectTime ignores an invalid time slot', () {
      provider.selectDate(weekday);
      provider.selectTime('10:00 am');

      expect(provider.selectedTime, isNull);
    });

    test('hasCompleteSelection is false when no date is selected', () {
      expect(provider.hasCompleteSelection, false);
    });

    test('hasCompleteSelection is false when only date is selected', () {
      provider.selectDate(weekend);

      expect(provider.hasCompleteSelection, false);
    });

    test('hasCompleteSelection is true after date and time are selected', () {
      provider.selectDate(weekend);
      provider.selectTime('10:00 am');

      expect(provider.hasCompleteSelection, true);
    });

    test('clearSelection removes selected date and time', () {
      provider.selectDate(weekend);
      provider.selectTime('10:00 am');

      provider.clearSelection();

      expect(provider.selectedDate, isNull);
      expect(provider.selectedTime, isNull);
      expect(provider.hasCompleteSelection, false);
    });
  });

  group('Selection clearing when availability changes', () {
    test('closing the selected weekday clears the selection', () {
      provider.selectDate(weekday);
      provider.selectTime('7:00 pm');

      provider.setDayOpen(DateTime.wednesday, false);

      expect(provider.selectedDate, isNull);
      expect(provider.selectedTime, isNull);
    });

    test('closing an unrelated weekday preserves the selection', () {
      provider.selectDate(weekday);
      provider.selectTime('7:00 pm');

      provider.setDayOpen(DateTime.friday, false);

      expect(provider.selectedDate, weekday);
      expect(provider.selectedTime, '7:00 pm');
    });

    test('adding a closed period covering selected date clears selection', () {
      provider.selectDate(weekday);
      provider.selectTime('7:00 pm');

      provider.addClosedPeriod(
        DateTime(2026, 12, 23),
        DateTime(2026, 12, 25),
        'Holiday',
      );

      expect(provider.selectedDate, isNull);
      expect(provider.selectedTime, isNull);
    });

    test('adding unrelated closed period preserves selection', () {
      provider.selectDate(weekday);
      provider.selectTime('7:00 pm');

      provider.addClosedPeriod(
        DateTime(2026, 12, 26),
        DateTime(2026, 12, 27),
        'Holiday',
      );

      expect(provider.selectedDate, weekday);
      expect(provider.selectedTime, '7:00 pm');
    });
  });

  group('Change notifications', () {
    test('selectDate notifies listeners', () {
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.selectDate(weekday);

      expect(notifications, 1);
    });

    test('selectTime notifies listeners for valid time', () {
      provider.selectDate(weekend);

      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.selectTime('10:00 am');

      expect(notifications, 1);
    });

    test('selectTime does not notify listeners for invalid time', () {
      provider.selectDate(weekday);

      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.selectTime('10:00 am');

      expect(notifications, 0);
    });

    test('clearSelection notifies listeners', () {
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.clearSelection();

      expect(notifications, 1);
    });

    test('setDayOpen notifies listeners', () {
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.setDayOpen(DateTime.wednesday, false);

      expect(notifications, 1);
    });

    test('addClosedPeriod notifies listeners', () {
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.addClosedPeriod(
        DateTime(2026, 12, 24),
        DateTime(2026, 12, 26),
        'Holiday',
      );

      expect(notifications, 1);
    });

    test('removeClosedPeriod does not notify for invalid index', () {
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.removeClosedPeriod(0);

      expect(notifications, 0);
    });
  });
}
