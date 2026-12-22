
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/appointment_model.dart';
import '../providers/app_provider.dart';
import '../features/availability/providers/availability_provider.dart';

const Color coolHorizon = Color(0xFF80AEE8);
const Color nightBordeaux = Color(0xFF5B0015);
const Color ivoryMist = Color(0xFFF7F2E0);

class OwnerScheduleScreen extends StatefulWidget {
  const OwnerScheduleScreen({super.key});

  @override
  State<OwnerScheduleScreen> createState() =>
      _OwnerScheduleScreenState();
}

class _OwnerScheduleScreenState extends State<OwnerScheduleScreen> {
  int _selectedIndex = 0;

  String _formatDate(DateTime date) {
    const weekdays = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
    ];

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${weekdays[date.weekday - 1]}, '
        '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  Future<void> _updateStatus(
    AppointmentModel appointment,
    String status,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$status Appointment?'),
        content: Text(
          'Are you sure you want to ${status.toLowerCase()} '
          'the appointment for ${appointment.customerName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(status),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    context.read<AppProvider>().updateAppointmentStatus(
      appointment.appointmentId,
      status == 'Confirm' ? 'Confirmed' : 'Rejected',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Appointment $status successfully.'),
      ),
    );
  }

  // Add or edit private owner notes
  Future<void> _editAppointmentNotes(
    AppointmentModel appointment,
  ) async {
    final controller = TextEditingController(
      text: appointment.ownerNotes ?? '',
    );

    final notes = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Appointment Notes'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Customer: ${appointment.customerName}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Write private notes about this appointment.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 5,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Enter appointment notes...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a note before saving.'),
                  ),
                );
                return;
              }

              Navigator.pop(
                dialogContext,
                controller.text.trim(),
              );
            },
            child: const Text('Save Notes'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (notes == null || !mounted) return;

    context.read<AppProvider>().updateOwnerNotes(
      appointment.appointmentId,
      notes,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Appointment notes saved successfully!'),
      ),
    );
  }

  Future<void> _rescheduleAppointment(
    AppointmentModel appointment,
  ) async {
    final app = context.read<AppProvider>();
    final availability = context.read<AvailabilityProvider>();

    DateTime selectedDate = appointment.appointmentDateTime;
    String? selectedTime;

    final originalTime = _formatTime(
      appointment.appointmentDateTime,
    );

    final originalSlots = availability.getAvailableSlots(selectedDate);

    if (originalSlots.contains(originalTime) &&
        !app.isTimeSlotBooked(
          appointment.appointmentDateTime,
          excludeAppointmentId: appointment.appointmentId,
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
                    excludeAppointmentId: appointment.appointmentId,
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
                      Text(
                        'Customer: ${appointment.customerName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),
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

                            final initialDate =
                                selectedDate.isBefore(today)
                                    ? today
                                    : selectedDate;

                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: initialDate,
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
                      const SizedBox(height: 20),
                      const Text(
                        'Available Time Slots',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (availableSlots.isEmpty)
                        const Text(
                          'No available time slots for this date. '
                          'Please choose another date.',
                          style: TextStyle(color: Colors.grey),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: availableSlots.map((time) {
                            return ChoiceChip(
                              label: Text(time),
                              selected: selectedTime == time,
                              selectedColor: coolHorizon,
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

    if (saved != true || !mounted || selectedTime == null) {
      return;
    }

    final newDateTime = _combineDateAndTime(
      selectedDate,
      selectedTime!,
    );

    final success = app.tryRescheduleAppointment(
      appointment.appointmentId,
      newDateTime,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Appointment rescheduled successfully!'
              : 'This time slot is no longer available. Please try another.',
        ),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    final appointments = List<AppointmentModel>.from(
      app.appointments,
    )..sort(
        (a, b) => a.appointmentDateTime.compareTo(
          b.appointmentDateTime,
        ),
      );

    return Scaffold(
      backgroundColor: ivoryMist,

      appBar: AppBar(
        backgroundColor: ivoryMist,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: nightBordeaux,
          ),
          tooltip: 'Back to Owner Dashboard',
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'My Schedule',
          style: TextStyle(
            color: nightBordeaux,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Owner schedule',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: nightBordeaux,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'My schedule',
                  style: TextStyle(
                    color: ivoryMist,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All appointments',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${appointments.length} bookings',
                    style: const TextStyle(
                      color: nightBordeaux,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (appointments.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.event_busy,
                        size: 45,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No appointments yet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Customer bookings will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...appointments.map(
                  (appointment) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppointmentCard(
                      appointment: appointment,
                      formattedDate: _formatDate(
                        appointment.appointmentDateTime,
                      ),
                      formattedTime: _formatTime(
                        appointment.appointmentDateTime,
                      ),
                      onConfirm: () {
                        _updateStatus(appointment, 'Confirm');
                      },
                      onReject: () {
                        _updateStatus(appointment, 'Reject');
                      },
                      onReschedule: () {
                        _rescheduleAppointment(appointment);
                      },
                      onNotes: () {
                        _editAppointmentNotes(appointment);
                      },
                    ),
                  ),
                ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: coolHorizon,
        unselectedItemColor: Colors.black87,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        onTap: (index) {
          if (index == 0) {
            setState(() {
              _selectedIndex = index;
            });
          } else {
            const labels = [
              'My Schedule',
              'Hours',
              'Inventory',
              'Service',
            ];

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${labels[index]} screen is not connected yet.',
                ),
              ),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.event_note),
            label: 'MySchedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.access_time),
            label: 'Hours',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Inventory',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            label: 'Service',
          ),
        ],
      ),
    );
  }
}

class AppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final String formattedDate;
  final String formattedTime;
  final VoidCallback onConfirm;
  final VoidCallback onReject;
  final VoidCallback onReschedule;
  final VoidCallback onNotes;

  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.formattedDate,
    required this.formattedTime,
    required this.onConfirm,
    required this.onReject,
    required this.onReschedule,
    required this.onNotes,
  });

  @override
  Widget build(BuildContext context) {
    final status = appointment.appointmentStatus;
    final normalizedStatus = status.toLowerCase();

    final Color statusColor =
        normalizedStatus == 'confirmed'
            ? Colors.green
            : normalizedStatus == 'cancelled' ||
                    normalizedStatus == 'rejected'
                ? Colors.red
                : Colors.orange;

    final isPending = normalizedStatus == 'pending';
    final canReschedule =
        normalizedStatus != 'cancelled' &&
        normalizedStatus != 'rejected';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  formattedDate,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                formattedTime,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: nightBordeaux,
                ),
              ),
            ],
          ),

          const Divider(height: 20),

          Text(
            appointment.customerName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text('Phone: ${appointment.customerPhone}'),

          const SizedBox(height: 5),

          Text(
            'Service: ${appointment.serviceName ?? 'Not specified'}',
          ),

          if (appointment.servicePrice != null) ...[
            const SizedBox(height: 5),
            Text(
              'Price: RM ${appointment.servicePrice!.toStringAsFixed(2)}',
            ),
          ],

          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: coolHorizon.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  appointment.depositPaid
                      ? 'Deposit Paid'
                      : 'Deposit Pending',
                  style: const TextStyle(
                    color: nightBordeaux,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          // Display saved owner notes
          if (appointment.ownerNotes != null &&
              appointment.ownerNotes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ivoryMist,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 15,
                        color: nightBordeaux,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Private Owner Notes',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: nightBordeaux,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    appointment.ownerNotes!,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onNotes,
                icon: const Icon(Icons.note_alt_outlined),
                label: Text(
                  appointment.ownerNotes == null ||
                          appointment.ownerNotes!.isEmpty
                      ? 'Add Notes'
                      : 'Edit Notes',
                ),
              ),

              if (isPending) ...[
                OutlinedButton(
                  onPressed: onConfirm,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.green,
                    side: const BorderSide(color: Colors.green),
                  ),
                  child: const Text('Confirm'),
                ),
                OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  child: const Text('Reject'),
                ),
              ],

              if (canReschedule)
                OutlinedButton(
                  onPressed: onReschedule,
                  child: const Text('Reschedule'),
                ),
            ],
          ),

          if (!isPending && !canReschedule)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'No further status actions available.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
