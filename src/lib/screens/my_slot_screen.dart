
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../features/availability/providers/availability_provider.dart';
import 'customer_dashboard_screen.dart';

class MySlotScreen extends StatelessWidget {
  const MySlotScreen({super.key});

  static const Color burgundy = Color(0xFF590019);
  static const Color cream = Color(0xFFF7F2E0);

  bool _isWithin48Hours(DateTime appointmentDateTime) {
    final deadline = appointmentDateTime.subtract(
      const Duration(hours: 48),
    );

    return DateTime.now().isAfter(deadline);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  DateTime _combineDateAndTime(DateTime date, String time) {
    final parts = time.trim().split(' ');
    final timeParts = parts[0].split(':');

    int hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);

    if (parts.length > 1) {
      final period = parts[1].toLowerCase();

      if (period == 'pm' && hour != 12) {
        hour += 12;
      }

      if (period == 'am' && hour == 12) {
        hour = 0;
      }
    }

    return DateTime(
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    );
  }

  void _showPolicyMessage(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('48-Hour Policy'),
        content: const Text(
          'Appointments cannot be cancelled or rescheduled '
          'less than 48 hours before the appointment time.\n\n'
          'Please contact the salon owner for assistance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelAppointment(
    BuildContext context,
    String appointmentId,
    DateTime appointmentDateTime,
  ) async {
    if (_isWithin48Hours(appointmentDateTime)) {
      _showPolicyMessage(context);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Appointment?'),
        content: const Text(
          'Are you sure you want to cancel this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Appointment'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Appointment'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    context.read<AppProvider>().updateAppointmentStatus(
      appointmentId,
      'Cancelled',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Appointment cancelled successfully.'),
      ),
    );
  }

  Future<void> _rescheduleAppointment(
    BuildContext context,
    String appointmentId,
    String customerName,
    DateTime appointmentDateTime,
  ) async {
    if (_isWithin48Hours(appointmentDateTime)) {
      _showPolicyMessage(context);
      return;
    }

    final app = context.read<AppProvider>();
    final availability = context.read<AvailabilityProvider>();

    DateTime selectedDate = appointmentDateTime;
    String? selectedTime;

    final originalTime = _formatTime(appointmentDateTime);
    final originalSlots = availability.getAvailableSlots(selectedDate);

    if (originalSlots.contains(originalTime) &&
        !app.isTimeSlotBooked(
          appointmentDateTime,
          excludeAppointmentId: appointmentId,
        )) {
      selectedTime = originalTime;
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            final availableSlots =
                availability.getAvailableSlots(selectedDate)
                    .where((time) {
              final dateTime = _combineDateAndTime(
                selectedDate,
                time,
              );

              return dateTime.isAfter(DateTime.now()) &&
                  !app.isTimeSlotBooked(
                    dateTime,
                    excludeAppointmentId: appointmentId,
                  );
            }).toList();

            if (selectedTime != null &&
                !availableSlots.contains(selectedTime)) {
              selectedTime = null;
            }

            return AlertDialog(
              title: const Text('Reschedule Appointment'),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Customer: $customerName'),

                      const SizedBox(height: 16),

                      const Text(
                        'Select New Date',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_month),
                          label: Text(_formatDate(selectedDate)),
                          onPressed: () async {
                            final now = DateTime.now();
                            final today = DateTime(
                              now.year,
                              now.month,
                              now.day,
                            );

                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: today,
                              lastDate: today.add(
                                const Duration(days: 365),
                              ),
                            );

                            if (pickedDate != null) {
                              dialogSetState(() {
                                selectedDate = DateTime(
                                  pickedDate.year,
                                  pickedDate.month,
                                  pickedDate.day,
                                );
                                selectedTime = null;
                              });
                            }
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text(
                        'Available Time Slots',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      if (availableSlots.isEmpty)
                        const Text(
                          'No available time slots. '
                          'Please choose another date.',
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: availableSlots.map((time) {
                            return ChoiceChip(
                              label: Text(time),
                              selected: selectedTime == time,
                              selectedColor: const Color(0xFF80AEE8),
                              onSelected: (_) {
                                dialogSetState(() {
                                  selectedTime = time;
                                });
                              },
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: selectedTime == null
                      ? null
                      : () {
                          Navigator.pop(dialogContext, true);
                        },
                  child: const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != true || !context.mounted || selectedTime == null) {
      return;
    }

    final newDateTime = _combineDateAndTime(
      selectedDate,
      selectedTime!,
    );

    final success = app.tryRescheduleAppointment(
      appointmentId,
      newDateTime,
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Appointment rescheduled successfully!'
              : 'This time slot is no longer available.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appointments = context.watch<AppProvider>().appointments;

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('My Slot'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const CustomerDashboardScreen(),
                ),
                (route) => false,
              );
            },
            icon: const Icon(Icons.home),
            label: const Text('Home'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: appointments.isEmpty
          ? const Center(
              child: Text(
                'No appointments yet.\nBook a service to get started.',
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: appointments.length,
              itemBuilder: (context, index) {
                final appt = appointments[index];

                final isActive =
                    appt.appointmentStatus.toLowerCase() != 'cancelled' &&
                    appt.appointmentStatus.toLowerCase() != 'rejected';

                final canChange =
                    isActive &&
                    !_isWithin48Hours(appt.appointmentDateTime);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                appt.customerName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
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
                          'Appointment: '
                          '${_formatDate(appt.appointmentDateTime)} '
                          '${_formatTime(appt.appointmentDateTime)}',
                        ),

                        const SizedBox(height: 8),

                        Text(
                          appt.depositPaid
                              ? 'Deposit Paid'
                              : 'Deposit Pending',
                          style: TextStyle(
                            color: appt.depositPaid
                                ? Colors.green
                                : Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        if (appt.designNotes != null &&
                            appt.designNotes!.isNotEmpty)
                          Text('Notes: ${appt.designNotes}'),

                        if (isActive) ...[
                          const SizedBox(height: 12),

                          if (!canChange)
                            const Text(
                              'Changes are not allowed within 48 hours '
                              'of the appointment.',
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                            ),

                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () {
                                  _rescheduleAppointment(
                                    context,
                                    appt.appointmentId,
                                    appt.customerName,
                                    appt.appointmentDateTime,
                                  );
                                },
                                child: const Text('Reschedule'),
                              ),

                              OutlinedButton(
                                onPressed: () {
                                  _cancelAppointment(
                                    context,
                                    appt.appointmentId,
                                    appt.appointmentDateTime,
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                child: const Text('Cancel Appointment'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
