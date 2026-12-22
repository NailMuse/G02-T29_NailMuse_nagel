import 'package:flutter_test/flutter_test.dart';
import 'package:src/providers/app_provider.dart';
import 'package:src/models/appointment_model.dart';
import 'package:src/models/deposit_model.dart';
import 'package:src/models/enums.dart';

void main() {
  late AppProvider provider;
  final now = DateTime(2026, 12, 23, 10, 0);

  AppointmentModel makeAppointment({
    String id = 'APT-001',
    String status = AppointmentStatus.pending,
    DateTime? date,
    bool depositPaid = false,
    bool reminderSent = false,
    double price = 100.0,
  }) {
    return AppointmentModel(
      appointmentId: id,
      customerId: 'CUS-001',
      customerName: 'Test Customer',
      customerPhone: '0123456789',
      appointmentDateTime: date ?? now.add(const Duration(days: 3)),
      appointmentStatus: status,
      serviceId: 'SRV-001',
      serviceName: 'Basic Manicure',
      servicePrice: price,
      designStyle: 'Minimalist',
      designColour: 'Pink',
      designReferenceUrl: '',
      designNotes: 'Simple design',
      depositPaid: depositPaid,
      reminderSent: reminderSent,
      appointmentCreatedAt: now,
    );
  }

  setUp(() {
    provider = AppProvider();
  });

  group('Appointment management', () {
    test('addAppointment adds appointment and creates pending deposit', () {
      provider.addAppointment(makeAppointment());

      expect(provider.appointments, hasLength(1));
      expect(provider.appointments.first.appointmentId, 'APT-001');
      expect(provider.depositFor('APT-001'), isNotNull);
      expect(provider.depositFor('APT-001')!.depositStatus,
          DepositStatus.pending);
      expect(provider.depositFor('APT-001')!.depositAmount, 20.0);
    });

    test('addAppointment creates verified deposit when already paid', () {
      provider.addAppointment(makeAppointment(depositPaid: true));

      expect(provider.depositFor('APT-001')!.depositStatus,
          DepositStatus.verified);
    });

    test('removeAppointment removes appointment and deposit', () {
      provider.addAppointment(makeAppointment());

      provider.removeAppointment('APT-001');

      expect(provider.appointments, isEmpty);
      expect(provider.depositFor('APT-001'), isNull);
    });

    test('updateAppointmentStatus changes status to confirmed', () {
      provider.addAppointment(makeAppointment());

      provider.updateAppointmentStatus('APT-001', 'CONFIRMED');

      expect(provider.appointments.first.appointmentStatus,
          AppointmentStatus.confirmed);
    });

    test('updateAppointmentStatus does nothing for unknown ID', () {
      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.updateAppointmentStatus('UNKNOWN', 'confirmed');

      expect(provider.appointments, isEmpty);
      expect(notifications, 0);
    });

    test('rescheduleAppointment updates date and resets status and reminder',
        () {
      provider.addAppointment(makeAppointment(
        status: AppointmentStatus.confirmed,
        reminderSent: true,
      ));

      final newDate = now.add(const Duration(days: 5));
      provider.rescheduleAppointment('APT-001', newDate);

      final updated = provider.appointments.first;
      expect(updated.appointmentDateTime, newDate);
      expect(updated.appointmentStatus, AppointmentStatus.pending);
      expect(updated.reminderSent, false);
    });

    test('rescheduleAppointment does nothing for unknown ID', () {
      provider.rescheduleAppointment(
        'UNKNOWN',
        now.add(const Duration(days: 5)),
      );

      expect(provider.appointments, isEmpty);
    });
  });

  group('Deposit management', () {
    test('recordDeposit stores deposit details', () {
      final deposit = DepositModel(
        depositId: 'DEP-001',
        appointmentId: 'APT-001',
        userId: 'CUS-001',
        depositAmount: 20.0,
        depositStatus: DepositStatus.pending,
        depositUpdatedAt: now,
      );

      provider.recordDeposit(deposit);

      expect(provider.depositFor('APT-001'), isNotNull);
      expect(provider.depositFor('APT-001')!.depositAmount, 20.0);
    });

    test('markDepositPaid verifies deposit and confirms pending appointment',
        () {
      provider.addAppointment(makeAppointment());

      provider.markDepositPaid('APT-001');

      expect(provider.appointments.first.depositPaid, true);
      expect(provider.appointments.first.appointmentStatus,
          AppointmentStatus.confirmed);
      expect(provider.depositFor('APT-001')!.depositStatus,
          DepositStatus.verified);
    });

    test('markDepositPaid preserves non-pending appointment status', () {
      provider.addAppointment(makeAppointment(
        status: AppointmentStatus.confirmed,
      ));

      provider.markDepositPaid('APT-001');

      expect(provider.appointments.first.appointmentStatus,
          AppointmentStatus.confirmed);
      expect(provider.appointments.first.depositPaid, true);
    });

    test('markDepositPaid does nothing for unknown appointment', () {
      provider.markDepositPaid('UNKNOWN');

      expect(provider.appointments, isEmpty);
      expect(provider.depositFor('UNKNOWN'), isNull);
    });

    test('forfeitDeposit updates deposit status and appointment payment flag',
        () {
      provider.addAppointment(makeAppointment(depositPaid: true));

      provider.forfeitDeposit('APT-001');

      expect(provider.appointments.first.depositPaid, false);
      expect(provider.depositFor('APT-001')!.depositStatus,
          DepositStatus.forfeited);
    });

    test('forfeitDeposit does nothing for unknown appointment', () {
      provider.forfeitDeposit('UNKNOWN');

      expect(provider.appointments, isEmpty);
    });
  });

  group('Reminder management', () {
    test('confirmed appointment within 24 hours qualifies for reminder', () {
      final appointment = makeAppointment(
        status: AppointmentStatus.confirmed,
        date: now.add(const Duration(hours: 12)),
      );

      expect(
        AppProvider.shouldTriggerReminder(appointment, now: now),
        true,
      );
    });

    test('appointment more than 24 hours away does not qualify', () {
      final appointment = makeAppointment(
        status: AppointmentStatus.confirmed,
        date: now.add(const Duration(hours: 25)),
      );

      expect(
        AppProvider.shouldTriggerReminder(appointment, now: now),
        false,
      );
    });

    test('appointment in the past does not qualify', () {
      final appointment = makeAppointment(
        status: AppointmentStatus.confirmed,
        date: now.subtract(const Duration(minutes: 1)),
      );

      expect(
        AppProvider.shouldTriggerReminder(appointment, now: now),
        false,
      );
    });

    test('pending appointment does not qualify for reminder', () {
      final appointment = makeAppointment(
        status: AppointmentStatus.pending,
        date: now.add(const Duration(hours: 2)),
      );

      expect(
        AppProvider.shouldTriggerReminder(appointment, now: now),
        false,
      );
    });

    test('appointment with reminder already sent does not qualify', () {
      final appointment = makeAppointment(
        status: AppointmentStatus.confirmed,
        reminderSent: true,
        date: now.add(const Duration(hours: 2)),
      );

      expect(
        AppProvider.shouldTriggerReminder(appointment, now: now),
        false,
      );
    });

    test('checkAndTriggerReminders marks eligible appointment as sent', () {
      provider.addAppointment(makeAppointment(
        status: AppointmentStatus.confirmed,
        date: now.add(const Duration(hours: 12)),
      ));

      final triggered = provider.checkAndTriggerReminders(now: now);

      expect(triggered, hasLength(1));
      expect(provider.appointments.first.reminderSent, true);
    });

    test('checkAndTriggerReminders does not trigger the same reminder twice',
        () {
      provider.addAppointment(makeAppointment(
        status: AppointmentStatus.confirmed,
        date: now.add(const Duration(hours: 12)),
      ));

      provider.checkAndTriggerReminders(now: now);
      final secondCheck = provider.checkAndTriggerReminders(now: now);

      expect(secondCheck, isEmpty);
    });

    test('checkAndTriggerReminders does not notify when nothing qualifies',
        () {
      provider.addAppointment(makeAppointment());

      var notifications = 0;
      provider.addListener(() => notifications++);

      provider.checkAndTriggerReminders(now: now);

      expect(notifications, 0);
    });

    test('upcomingRemindersFor returns confirmed appointments within 24 hours',
        () {
      final upcoming = makeAppointment(
        id: 'APT-NEAR',
        status: AppointmentStatus.confirmed,
        date: now.add(const Duration(hours: 3)),
      );

      final later = makeAppointment(
        id: 'APT-LATER',
        status: AppointmentStatus.confirmed,
        date: now.add(const Duration(hours: 30)),
      );

      final result = provider.upcomingRemindersFor(
        [upcoming, later],
        now: now,
      );

      expect(result, hasLength(1));
      expect(result.first.appointmentId, 'APT-NEAR');
    });
  });

  group('Owner notes and receipts', () {
    test('setOwnerNote stores trimmed note', () {
      provider.setOwnerNote('APT-001', '  Customer prefers pink  ');

      expect(
        provider.ownerNoteFor('APT-001'),
        'Customer prefers pink',
      );
    });

    test('setOwnerNote removes note when empty', () {
      provider.setOwnerNote('APT-001', 'Existing note');
      provider.setOwnerNote('APT-001', '   ');

      expect(provider.ownerNoteFor('APT-001'), '');
    });

    test('ownerNoteFor returns empty string for missing note', () {
      expect(provider.ownerNoteFor('UNKNOWN'), '');
    });

    test('setReceipt stores receipt filename', () {
      provider.setReceipt('APT-001', 'receipt.png');

      expect(provider.receiptFor('APT-001'), 'receipt.png');
    });

    test('setReceipt updates existing deposit receipt', () {
      provider.addAppointment(makeAppointment());
      provider.setReceipt('APT-001', 'receipt.png');

      expect(
        provider.depositFor('APT-001')!.receiptImageUrl,
        'receipt.png',
      );
    });

    test('receiptFor returns empty string when no receipt exists', () {
      expect(provider.receiptFor('UNKNOWN'), '');
    });
  });

  group('Booked slot labels', () {
    test('returns booked time label for matching date', () {
      provider.addAppointment(makeAppointment(
        date: DateTime(2026, 12, 26, 14, 30),
      ));

      final labels = provider.bookedSlotLabels(DateTime(2026, 12, 26));

      expect(labels, contains('2:30 pm'));
    });

    test('excludes cancelled appointments', () {
      provider.addAppointment(makeAppointment(
        status: AppointmentStatus.cancelled,
        date: DateTime(2026, 12, 26, 14, 30),
      ));

      final labels = provider.bookedSlotLabels(DateTime(2026, 12, 26));

      expect(labels, isEmpty);
    });

    test('excludes rejected appointments', () {
      provider.addAppointment(makeAppointment(
        status: 'rejected',
        date: DateTime(2026, 12, 26, 14, 30),
      ));

      final labels = provider.bookedSlotLabels(DateTime(2026, 12, 26));

      expect(labels, isEmpty);
    });

    test('excludes appointments on a different date', () {
      provider.addAppointment(makeAppointment(
        date: DateTime(2026, 12, 27, 14, 30),
      ));

      final labels = provider.bookedSlotLabels(DateTime(2026, 12, 26));

      expect(labels, isEmpty);
    });

    test('formats midnight as 12 am', () {
      provider.addAppointment(makeAppointment(
        date: DateTime(2026, 12, 26, 0, 0),
      ));

      final labels = provider.bookedSlotLabels(DateTime(2026, 12, 26));

      expect(labels, contains('12:00 am'));
    });

    test('formats noon as 12 pm', () {
      provider.addAppointment(makeAppointment(
        date: DateTime(2026, 12, 26, 12, 0),
      ));

      final labels = provider.bookedSlotLabels(DateTime(2026, 12, 26));

      expect(labels, contains('12:00 pm'));
    });
  });
}
