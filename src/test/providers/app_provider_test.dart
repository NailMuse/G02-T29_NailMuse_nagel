
import 'package:flutter_test/flutter_test.dart';

import 'package:src/models/appointment_model.dart';
import 'package:src/providers/app_provider.dart';

void main() {
  group('Appointment Booking Concurrency Tests', () {
    late AppProvider appProvider;

    setUp(() {
      appProvider = AppProvider();
    });

    test(
      'Two booking attempts for the same time slot '
      'should not create duplicate appointments',
      () async {
        final dateTime = DateTime(2026, 12, 23, 19, 0);

        final firstAppointment = AppointmentModel(
          appointmentId: 'A001',
          customerId: 'C001',
          customerName: 'Customer One',
          customerPhone: '0123456789',
          appointmentDateTime: dateTime,
          appointmentStatus: 'pending',
          depositPaid: false,
          reminderSent: false,
          appointmentCreatedAt: DateTime(2026, 12, 20),
        );

        final secondAppointment = AppointmentModel(
          appointmentId: 'A002',
          customerId: 'C002',
          customerName: 'Customer Two',
          customerPhone: '0198765432',
          appointmentDateTime: dateTime,
          appointmentStatus: 'pending',
          depositPaid: false,
          reminderSent: false,
          appointmentCreatedAt: DateTime(2026, 12, 20),
        );

        // Simulate two booking attempts in the same event loop.
        final results = await Future.wait([
          Future<bool>.sync(
            () => appProvider.tryAddAppointment(firstAppointment),
          ),
          Future<bool>.sync(
            () => appProvider.tryAddAppointment(secondAppointment),
          ),
        ]);

        // Only one booking should succeed.
        expect(results.where((result) => result).length, 1);

        // Only one appointment should be stored.
        expect(appProvider.appointments.length, 1);

        // The time slot should now be unavailable.
        expect(appProvider.isTimeSlotBooked(dateTime), true);
      },
    );
  });
}
