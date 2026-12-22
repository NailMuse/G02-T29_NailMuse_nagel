import 'package:flutter_test/flutter_test.dart';
import 'package:src/models/deposit_model.dart';
import 'package:src/models/appointment_model.dart';
import 'package:src/models/enums.dart';

void main() {
  group('DepositModel', () {
    final now = DateTime(2026, 12, 23, 10);

    test('calculates minimum deposit at 20%', () {
      expect(DepositModel.calculateMinimumDeposit(100), 20.00);
      expect(DepositModel.calculateMinimumDeposit(250), 50.00);
    });

    test('rounds deposit to two decimal places', () {
      expect(DepositModel.calculateMinimumDeposit(99.99), 20.00);
      expect(DepositModel.calculateMinimumDeposit(12.50), 2.50);
    });

    test('returns zero for zero or negative service price', () {
      expect(DepositModel.calculateMinimumDeposit(0), 0.0);
      expect(DepositModel.calculateMinimumDeposit(-50), 0.0);
    });

    test('forfeits deposit when cancellation is less than 48 hours before appointment', () {
      final appointment = now.add(const Duration(hours: 47));

      expect(
        DepositModel.statusAfterCancellation(
          appointmentDateTime: appointment,
          currentDepositStatus: DepositStatus.verified,
          now: now,
        ),
        DepositStatus.forfeited,
      );
    });

    test('preserves status when cancellation is exactly 48 hours before appointment', () {
      final appointment = now.add(const Duration(hours: 48));

      expect(
        DepositModel.statusAfterCancellation(
          appointmentDateTime: appointment,
          currentDepositStatus: DepositStatus.verified,
          now: now,
        ),
        DepositStatus.verified,
      );
    });

    test('preserves status when cancellation is more than 48 hours before appointment', () {
      final appointment = now.add(const Duration(hours: 72));

      expect(
        DepositModel.statusAfterCancellation(
          appointmentDateTime: appointment,
          currentDepositStatus: DepositStatus.pending,
          now: now,
        ),
        DepositStatus.pending,
      );
    });

    test('converts deposit to map and back', () {
      final deposit = DepositModel(
        depositId: 'D001',
        appointmentId: 'A001',
        userId: 'U001',
        depositAmount: 25.50,
        depositStatus: DepositStatus.verified,
        receiptImageUrl: 'receipt.jpg',
        depositUpdatedAt: now,
      );

      final restored = DepositModel.fromMap(deposit.toMap());

      expect(restored.depositId, deposit.depositId);
      expect(restored.appointmentId, deposit.appointmentId);
      expect(restored.userId, deposit.userId);
      expect(restored.depositAmount, deposit.depositAmount);
      expect(restored.depositStatus, deposit.depositStatus);
      expect(restored.receiptImageUrl, deposit.receiptImageUrl);
      expect(restored.depositUpdatedAt, deposit.depositUpdatedAt);
    });

    test('uses defaults for missing deposit map fields', () {
      final deposit = DepositModel.fromMap({});

      expect(deposit.depositId, '');
      expect(deposit.appointmentId, '');
      expect(deposit.userId, '');
      expect(deposit.depositAmount, 0.0);
      expect(deposit.depositStatus, DepositStatus.pending);
      expect(deposit.receiptImageUrl, isNull);
      expect(
        deposit.depositUpdatedAt,
        DateTime.fromMillisecondsSinceEpoch(0),
      );
    });

    test('copyWith updates selected deposit fields', () {
      final original = DepositModel(
        depositId: 'D001',
        appointmentId: 'A001',
        userId: 'U001',
        depositAmount: 20,
        depositStatus: DepositStatus.pending,
        depositUpdatedAt: now,
      );

      final updated = original.copyWith(
        depositAmount: 30,
        depositStatus: DepositStatus.verified,
      );

      expect(updated.depositAmount, 30);
      expect(updated.depositStatus, DepositStatus.verified);
      expect(updated.depositId, original.depositId);
      expect(updated.appointmentId, original.appointmentId);
    });
  });

  group('AppointmentModel', () {
    final now = DateTime(2026, 12, 23, 10);

    test('converts appointment to map and back', () {
      final appointment = AppointmentModel(
        appointmentId: 'A001',
        customerId: 'U001',
        customerName: 'Test Customer',
        customerPhone: '0123456789',
        appointmentDateTime: now.add(const Duration(days: 2)),
        appointmentStatus: AppointmentStatus.confirmed,
        serviceId: 'S001',
        serviceName: 'Gel Manicure',
        servicePrice: 120.0,
        designStyle: 'Minimalist',
        designColour: 'Pink',
        designReferenceUrl: 'design.jpg',
        designNotes: 'Simple nail design',
        depositPaid: true,
        reminderSent: false,
        appointmentCreatedAt: now,
      );

      final restored = AppointmentModel.fromMap(appointment.toMap());

      expect(restored.appointmentId, appointment.appointmentId);
      expect(restored.customerId, appointment.customerId);
      expect(restored.customerName, appointment.customerName);
      expect(restored.customerPhone, appointment.customerPhone);
      expect(restored.appointmentDateTime, appointment.appointmentDateTime);
      expect(restored.appointmentStatus, appointment.appointmentStatus);
      expect(restored.serviceId, appointment.serviceId);
      expect(restored.serviceName, appointment.serviceName);
      expect(restored.servicePrice, appointment.servicePrice);
      expect(restored.designStyle, appointment.designStyle);
      expect(restored.designColour, appointment.designColour);
      expect(restored.designReferenceUrl, appointment.designReferenceUrl);
      expect(restored.designNotes, appointment.designNotes);
      expect(restored.depositPaid, appointment.depositPaid);
      expect(restored.reminderSent, appointment.reminderSent);
      expect(restored.appointmentCreatedAt, appointment.appointmentCreatedAt);
    });

    test('uses defaults for missing optional appointment fields', () {
      final appointment = AppointmentModel.fromMap({
        'appointmentDateTime': now.toIso8601String(),
        'appointmentCreatedAt': now.toIso8601String(),
      });

      expect(appointment.appointmentId, '');
      expect(appointment.customerId, '');
      expect(appointment.customerName, '');
      expect(appointment.customerPhone, '');
      expect(appointment.appointmentStatus, AppointmentStatus.pending);
      expect(appointment.serviceId, isNull);
      expect(appointment.serviceName, isNull);
      expect(appointment.servicePrice, isNull);
      expect(appointment.designStyle, isNull);
      expect(appointment.designNotes, isNull);
      expect(appointment.depositPaid, false);
      expect(appointment.reminderSent, false);
    });

    test('converts integer service price to double', () {
      final appointment = AppointmentModel.fromMap({
        'appointmentDateTime': now.toIso8601String(),
        'appointmentCreatedAt': now.toIso8601String(),
        'servicePrice': 120,
      });

      expect(appointment.servicePrice, 120.0);
    });
  });
}

