// lib/screens/my_slot_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/services/auth_service.dart';
import '../features/availability/providers/availability_provider.dart';
import '../models/appointment_model.dart';
import '../models/deposit_model.dart';
import '../models/enums.dart';
import '../providers/app_provider.dart';
import 'customer_dashboard_screen.dart';

class MySlotScreen extends StatelessWidget {
  const MySlotScreen({super.key});

  // Change the date and time of a booking (FR-03).
  // Only allowed at least 48 hours before the appointment.
  Future<void> _askReschedule(
    BuildContext context,
    AppointmentModel appt,
  ) async {
    final hoursLeft =
        appt.appointmentDateTime.difference(DateTime.now()).inHours;

    if (hoursLeft < 48) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reschedule Policy'),
          content: const Text(
            'Rescheduling or cancellation must be done at least 48 hours '
            'before the appointment.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final availability = context.read<AvailabilityProvider>();
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      helpText: 'Choose a new date',
      selectableDayPredicate: (day) {
        if (!availability.isDateOpen(day)) return false;
        final booked = context.read<AppProvider>().bookedSlotLabels(day);
        return !AvailabilityProvider.slotsFor(day)
            .every((slot) => booked.contains(slot));
      },
    );

    if (date == null || !context.mounted) return;

    final booked = context.read<AppProvider>().bookedSlotLabels(date);
    final slots = AvailabilityProvider.slotsFor(date)
        .where((slot) => !booked.contains(slot))
        .toList();

    if (slots.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This date is full. Please choose another date.'),
        ),
      );
      return;
    }

    final time = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Choose a new time'),
        children: slots
            .map(
              (slot) => SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, slot),
                child: Text(slot),
              ),
            )
            .toList(),
      ),
    );

    if (time == null || !context.mounted) return;

    // "10:00 am" -> hour and minute
    final parts = time.split(' ');
    final hm = parts[0].split(':');
    var hour = int.parse(hm[0]);
    final minute = int.parse(hm[1]);
    if (parts[1] == 'pm' && hour != 12) hour += 12;
    if (parts[1] == 'am' && hour == 12) hour = 0;

    context.read<AppProvider>().rescheduleAppointment(
          appt.appointmentId,
          DateTime(date.year, date.month, date.day, hour, minute),
        );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Your booking was moved. Waiting for the owner to confirm.',
        ),
      ),
    );
  }

  // UI-07b Late cancellation warning (same design as the wireframe).
  Widget _lateCancelDialog(BuildContext dialogContext, double deposit) {
    const bordeaux = Color(0xFF5B0015);
    const errorRed = Color(0xFFC62828);
    const ink = Color(0xFF2A1A1D);

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: errorRed, size: 30),
                SizedBox(width: 10),
                Text(
                  'Late cancellation',
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Your appointment is in less than 48 hours.',
              style: TextStyle(fontSize: 14, height: 1.5, color: ink),
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: ink,
                ),
                children: [
                  const TextSpan(
                    text: 'If you cancel now, your deposit of ',
                  ),
                  TextSpan(
                    text: 'RM ${deposit.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const TextSpan(
                    text: ' will not be returned. You must book again.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: bordeaux,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Keep my appointment'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: errorRed,
                  side: const BorderSide(color: errorRed, width: 1.5),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Cancel anyway'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // UI-07b: a cancel less than 48 hours before the appointment
  // shows the Late Cancellation pop-up (the deposit is not returned).
  Future<void> _askCancel(
    BuildContext context,
    AppointmentModel appt,
  ) async {
    final hoursLeft =
        appt.appointmentDateTime.difference(DateTime.now()).inHours;
    final isLate = hoursLeft < 48;

    // Deposit is at least 20% of the service price (FR-11).
    final deposit =
        DepositModel.calculateMinimumDeposit(appt.servicePrice ?? 0);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => isLate
          ? _lateCancelDialog(dialogContext, deposit)
          : AlertDialog(
              title: const Text('Cancel Booking?'),
              content: const Text(
                'Do you want to cancel this booking? '
                'Your deposit is kept for you.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Keep Booking'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Yes, Cancel'),
                ),
              ],
            ),
    );

    if (confirmed == true && context.mounted) {
      context.read<AppProvider>().updateAppointmentStatus(
            appt.appointmentId,
            AppointmentStatus.cancelled,
          );
    }
  }

  static String _formatDateTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year} $hour12:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final allAppointments = appProvider.appointments;

    // FR-06: Safely mark confirmed bookings within 24 hours as reminded.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.read<AppProvider>().checkAndTriggerReminders();
      }
    });

    // Each customer sees only their own bookings.
    // The owner (viewing as customer) sees all. A guest sees none.
    final user = AuthService.currentUser;
    final List<AppointmentModel> appointments = user == null
        ? <AppointmentModel>[]
        : user.isOwner
            ? allAppointments
            : allAppointments
                .where((a) => a.customerId == user.email)
                .toList();

    final reminders = appProvider.upcomingRemindersFor(appointments);

    final bool isInsideDashboard =
        context.findAncestorWidgetOfExactType<CustomerDashboardScreen>() !=
            null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Slot'),
      ),
      body: appointments.isEmpty
          ? const Center(
              child: Text(
                'No appointments yet.\nBook a service to get started.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // FR-06: Upcoming 24-hour reminder banner for confirmed bookings.
                for (final reminder in reminders)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE8F8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF5B0015)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          color: Color(0xFF5B0015),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Appointment Reminder',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5B0015),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${reminder.serviceName ?? 'Nail Appointment'} '
                                'on ${_formatDateTime(reminder.appointmentDateTime)}',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Customer appointment cards.
                for (final appt in appointments) ...[
                  Builder(
                    builder: (context) {
                      final deposit = context
                          .watch<AppProvider>()
                          .depositFor(appt.appointmentId);
                      final isForfeited =
                          deposit?.depositStatus == DepositStatus.forfeited;
                      final isVerified = appt.depositPaid ||
                          deposit?.depositStatus == DepositStatus.verified;
                      final hasReceipt = context
                          .watch<AppProvider>()
                          .receiptFor(appt.appointmentId)
                          .isNotEmpty;

                      final String depositLabel = isForfeited
                          ? 'Deposit Forfeited (Cancelled < 48h)'
                          : isVerified
                              ? 'Deposit Verified'
                              : hasReceipt
                                  ? 'Receipt sent. Waiting for the owner to check.'
                                  : 'Deposit Pending (RM ${DepositModel.calculateMinimumDeposit(appt.servicePrice ?? 0).toStringAsFixed(2)})';

                      final Color depositColor = isForfeited
                          ? Colors.red
                          : isVerified
                              ? Colors.green
                              : Colors.orange;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    appt.customerName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Chip(
                                    backgroundColor: const Color(0xFFDCE8F8),
                                    label: Text(
                                      appt.appointmentStatus,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(appt.customerPhone),
                              const SizedBox(height: 8),
                              Text(
                                'Appointment: ${_formatDateTime(appt.appointmentDateTime)}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                depositLabel,
                                style: TextStyle(
                                  color: depositColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (appt.designNotes != null &&
                                  appt.designNotes!.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text('Notes: ${appt.designNotes}'),
                              ],
                              const SizedBox(height: 12),
                              if (appt.appointmentStatus.toLowerCase() !=
                                      AppointmentStatus.cancelled &&
                                  appt.appointmentStatus.toLowerCase() !=
                                      'rejected')
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () =>
                                          _askReschedule(context, appt),
                                      child: const Text('Reschedule'),
                                    ),
                                    OutlinedButton(
                                      onPressed: () =>
                                          _askCancel(context, appt),
                                      child: const Text('Cancel'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
      bottomNavigationBar: isInsideDashboard
          ? null
          : NavigationBar(
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFDCE8F8),
              selectedIndex: 1,
              onDestinationSelected: (index) {
                if (index == 1) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CustomerDashboardScreen(),
                  ),
                  (route) => false,
                );
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: 'Book Now',
                ),
                NavigationDestination(
                  icon: Icon(Icons.event_note_outlined),
                  selectedIcon: Icon(Icons.event_note),
                  label: 'My Slot',
                ),
                NavigationDestination(
                  icon: Icon(Icons.auto_awesome_outlined),
                  selectedIcon: Icon(Icons.auto_awesome),
                  label: 'Nail Muse AI',
                ),
              ],
            ),
    );
  }
}