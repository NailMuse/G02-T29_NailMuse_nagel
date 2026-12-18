import 'package:flutter/foundation.dart';

import '../data/mock_data.dart';
import '../models/appointment_model.dart';
import '../models/deposit_model.dart';
import '../models/enums.dart';
import '../models/inventory_item_model.dart';
import '../models/service_model.dart';

class AppProvider with ChangeNotifier {
  final List<ServiceModel> _services = MockData.services;

  final List<AppointmentModel> _appointments = [];

  final List<InventoryItemModel> _inventory = MockData.inventoryItems;

  final Map<String, DepositModel> _deposits = {};

  List<ServiceModel> get services => _services;

  List<AppointmentModel> get appointments => _appointments;

  List<InventoryItemModel> get inventory => _inventory;

  List<DepositModel> get deposits => _deposits.values.toList();

  DepositModel? depositFor(String appointmentId) => _deposits[appointmentId];

  // FR-07 Inventory (Issue #19)
  void addInventoryItem(InventoryItemModel item) {
    _inventory.insert(0, item);
    notifyListeners();
  }

  void updateInventoryQuantity(String itemId, int newQuantity) {
    final index = _inventory.indexWhere((x) => x.itemId == itemId);
    if (index == -1 || newQuantity < 0) return;
    _inventory[index] = _inventory[index].copyWith(
      itemQuantity: newQuantity,
      itemUpdatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  // Service management
  void addService(ServiceModel service) {
    _services.add(service);
    notifyListeners();
  }

  void updateService(ServiceModel updatedService) {
    final index = _services.indexWhere(
      (service) => service.serviceId == updatedService.serviceId,
    );
    if (index == -1) return;
    _services[index] = updatedService;
    notifyListeners();
  }

  void removeService(String serviceId) {
    _services.removeWhere((service) => service.serviceId == serviceId);
    notifyListeners();
  }

  // Appointment management
  void addAppointment(AppointmentModel appointment) {
    _appointments.add(appointment);

    // Ensure a matching deposit record always exists for FR-11 tracking.
    _deposits.putIfAbsent(
      appointment.appointmentId,
      () => DepositModel(
        depositId: 'DEP-${appointment.appointmentId}',
        appointmentId: appointment.appointmentId,
        userId: appointment.customerId,
        depositAmount: DepositModel.calculateMinimumDeposit(
          appointment.servicePrice ?? 0.0,
        ),
        depositStatus: appointment.depositPaid
            ? DepositStatus.verified
            : DepositStatus.pending,
        receiptImageUrl: _receipts[appointment.appointmentId],
        depositUpdatedAt: DateTime.now(),
      ),
    );

    notifyListeners();
  }

  void removeAppointment(String appointmentId) {
    _appointments.removeWhere((appt) => appt.appointmentId == appointmentId);
    _deposits.remove(appointmentId);
    notifyListeners();
  }

  void updateAppointmentStatus(
    String appointmentId,
    String status, {
    DateTime? now,
  }) {
    final index = _appointments.indexWhere(
      (appt) => appt.appointmentId == appointmentId,
    );
    if (index == -1) return;

    final appointment = _appointments[index];
    final normalizedStatus = status.toLowerCase();

    // BR-13: If cancelled less than 48 hours prior, mark deposit as forfeited.
    if (normalizedStatus == AppointmentStatus.cancelled) {
      final existingDeposit = _deposits[appointmentId];
      final nextDepositStatus = DepositModel.statusAfterCancellation(
        appointmentDateTime: appointment.appointmentDateTime,
        currentDepositStatus: existingDeposit?.depositStatus ??
            (appointment.depositPaid
                ? DepositStatus.verified
                : DepositStatus.pending),
        now: now,
      );

      if (existingDeposit != null) {
        _deposits[appointmentId] = existingDeposit.copyWith(
          depositStatus: nextDepositStatus,
          depositUpdatedAt: now ?? DateTime.now(),
        );
      }
    }

    _appointments[index] = _copyAppointment(
      appointment,
      appointmentStatus: normalizedStatus,
    );

    notifyListeners();
  }

  // FR-11: Record initial deposit details when a booking is submitted.
  void recordDeposit(DepositModel deposit) {
    _deposits[deposit.appointmentId] = deposit;
    if (deposit.receiptImageUrl != null &&
        deposit.receiptImageUrl!.isNotEmpty) {
      _receipts[deposit.appointmentId] = deposit.receiptImageUrl!;
    }
    notifyListeners();
  }

  // FR-11: Owner verifies that the deposit was received.
  void markDepositPaid(String appointmentId) {
    final index = _appointments.indexWhere(
      (appt) => appt.appointmentId == appointmentId,
    );
    if (index == -1) return;

    final appointment = _appointments[index];
    final nextStatus =
        appointment.appointmentStatus.toLowerCase() == AppointmentStatus.pending
            ? AppointmentStatus.confirmed
            : appointment.appointmentStatus;

    _appointments[index] = _copyAppointment(
      appointment,
      appointmentStatus: nextStatus,
      depositPaid: true,
    );

    final existing = _deposits[appointmentId];
    _deposits[appointmentId] = (existing ??
            DepositModel(
              depositId: 'DEP-$appointmentId',
              appointmentId: appointmentId,
              userId: appointment.customerId,
              depositAmount: DepositModel.calculateMinimumDeposit(
                appointment.servicePrice ?? 0.0,
              ),
              depositStatus: DepositStatus.verified,
              receiptImageUrl: _receipts[appointmentId],
              depositUpdatedAt: DateTime.now(),
            ))
        .copyWith(
      depositStatus: DepositStatus.verified,
      depositUpdatedAt: DateTime.now(),
    );

    notifyListeners();
  }

  // FR-11: Explicitly forfeit a deposit (e.g. late cancellation / no-show).
  void forfeitDeposit(String appointmentId) {
    final index = _appointments.indexWhere(
      (appt) => appt.appointmentId == appointmentId,
    );
    if (index == -1) return;

    final appointment = _appointments[index];
    _appointments[index] = _copyAppointment(
      appointment,
      depositPaid: false,
    );

    final existing = _deposits[appointmentId];
    if (existing != null) {
      _deposits[appointmentId] = existing.copyWith(
        depositStatus: DepositStatus.forfeited,
        depositUpdatedAt: DateTime.now(),
      );
    }

    notifyListeners();
  }

  // FR-06: Pure check for whether a confirmed booking qualifies for a 24h reminder.
  static bool shouldTriggerReminder(
    AppointmentModel appointment, {
    DateTime? now,
  }) {
    if (appointment.appointmentStatus.toLowerCase() !=
        AppointmentStatus.confirmed) {
      return false;
    }
    if (appointment.reminderSent) {
      return false;
    }
    final referenceTime = now ?? DateTime.now();
    final minutesUntil =
        appointment.appointmentDateTime.difference(referenceTime).inMinutes;
    return minutesUntil >= 0 && minutesUntil <= 24 * 60;
  }

  // FR-06: Marks eligible confirmed bookings within 24 hours as reminderSent = true.
  List<AppointmentModel> checkAndTriggerReminders({DateTime? now}) {
    final triggered = <AppointmentModel>[];
    bool changed = false;

    for (var i = 0; i < _appointments.length; i++) {
      final appt = _appointments[i];
      if (shouldTriggerReminder(appt, now: now)) {
        final updated = _copyAppointment(appt, reminderSent: true);
        _appointments[i] = updated;
        triggered.add(updated);
        changed = true;
      }
    }

    if (changed) {
      notifyListeners();
    }
    return triggered;
  }

  // FR-06: Returns upcoming confirmed appointments within 24 hours for MySlotScreen.
  List<AppointmentModel> upcomingRemindersFor(
    List<AppointmentModel> visibleAppointments, {
    DateTime? now,
  }) {
    final referenceTime = now ?? DateTime.now();
    return visibleAppointments.where((appt) {
      if (appt.appointmentStatus.toLowerCase() !=
          AppointmentStatus.confirmed) {
        return false;
      }
      final minutesUntil =
          appt.appointmentDateTime.difference(referenceTime).inMinutes;
      return minutesUntil >= 0 && minutesUntil <= 24 * 60;
    }).toList();
  }

  // FR-03: Customer reschedules >= 48 hours prior; resets status to pending & reminderSent to false.
  void rescheduleAppointment(String appointmentId, DateTime newDateTime) {
    final index = _appointments.indexWhere(
      (appt) => appt.appointmentId == appointmentId,
    );
    if (index == -1) return;

    final appointment = _appointments[index];
    _appointments[index] = _copyAppointment(
      appointment,
      appointmentDateTime: newDateTime,
      appointmentStatus: AppointmentStatus.pending,
      reminderSent: false,
    );

    notifyListeners();
  }

  // FR-12: Private notes of the owner for each appointment.
  final Map<String, String> _ownerNotes = {};

  String ownerNoteFor(String appointmentId) =>
      _ownerNotes[appointmentId] ?? '';

  void setOwnerNote(String appointmentId, String note) {
    final text = note.trim();
    if (text.isEmpty) {
      _ownerNotes.remove(appointmentId);
    } else {
      _ownerNotes[appointmentId] = text;
    }
    notifyListeners();
  }

  // FR-11: Filename of the deposit receipt attached by the customer.
  final Map<String, String> _receipts = {};

  String receiptFor(String appointmentId) => _receipts[appointmentId] ?? '';

  void setReceipt(String appointmentId, String fileName) {
    _receipts[appointmentId] = fileName;
    final existing = _deposits[appointmentId];
    if (existing != null) {
      _deposits[appointmentId] = existing.copyWith(
        receiptImageUrl: fileName,
        depositUpdatedAt: DateTime.now(),
      );
    }
    notifyListeners();
  }

  Set<String> bookedSlotLabels(DateTime date) {
    final labels = <String>{};

    for (final appt in _appointments) {
      final status = appt.appointmentStatus.toLowerCase();
      if (status == AppointmentStatus.cancelled || status == 'rejected') {
        continue;
      }

      final d = appt.appointmentDateTime;
      if (d.year != date.year || d.month != date.month || d.day != date.day) {
        continue;
      }

      final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
      final minute = d.minute.toString().padLeft(2, '0');
      final period = d.hour >= 12 ? 'pm' : 'am';
      labels.add('$hour12:$minute $period');
    }

    return labels;
  }

  AppointmentModel _copyAppointment(
    AppointmentModel appointment, {
    DateTime? appointmentDateTime,
    String? appointmentStatus,
    bool? depositPaid,
    bool? reminderSent,
  }) {
    return AppointmentModel(
      appointmentId: appointment.appointmentId,
      customerId: appointment.customerId,
      customerName: appointment.customerName,
      customerPhone: appointment.customerPhone,
      appointmentDateTime:
          appointmentDateTime ?? appointment.appointmentDateTime,
      appointmentStatus: appointmentStatus ?? appointment.appointmentStatus,
      serviceId: appointment.serviceId,
      serviceName: appointment.serviceName,
      servicePrice: appointment.servicePrice,
      designStyle: appointment.designStyle,
      designColour: appointment.designColour,
      designReferenceUrl: appointment.designReferenceUrl,
      designNotes: appointment.designNotes,
      depositPaid: depositPaid ?? appointment.depositPaid,
      reminderSent: reminderSent ?? appointment.reminderSent,
      appointmentCreatedAt: appointment.appointmentCreatedAt,
    );
  }
}