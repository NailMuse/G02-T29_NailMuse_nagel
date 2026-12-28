// UI-08 Owner Schedule (FR-02, FR-03, FR-06, FR-11, FR-14).
// Shows today's date and the REAL bookings made by customers.
// The owner can confirm or reject a booking and verify or forfeit the deposit.
// The low stock banner reads the real Inventory.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/appointment_model.dart';
import '../models/deposit_model.dart';
import '../models/enums.dart';
import '../providers/app_provider.dart';
import '../widgets/owner_actions.dart';

// NailMuse official colour palette
const Color coolHorizon = Color(0xFF80AEE8);
const Color nightBordeaux = Color(0xFF5B0015);
const Color ivoryMist = Color(0xFFF7F2E0);

class OwnerScheduleScreen extends StatelessWidget {
  const OwnerScheduleScreen({super.key, this.embedded = false});

  /// true when this screen is shown inside OwnerShellScreen.
  /// The shell draws the bottom bar.
  final bool embedded;

  static const List<String> _days = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _dateText(DateTime d) =>
      '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}';

  static String _timeText(DateTime d) {
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'pm' : 'am';
    return '$hour12:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    // FR-06: Safely mark confirmed bookings within 24 hours as reminded.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.read<AppProvider>().checkAndTriggerReminders();
      }
    });

    final now = DateTime.now();
    final allAppointments = List<AppointmentModel>.from(app.appointments);

    // UPCOMING:
    // Appointment date has not passed AND appointment is not completed.
    final upcomingAppointments = allAppointments
        .where(
          (a) =>
              !a.appointmentDateTime.isBefore(now) &&
              a.appointmentStatus.toLowerCase() !=
                  AppointmentStatus.completed.toLowerCase(),
        )
        .toList()
      ..sort(
        (a, b) =>
            a.appointmentDateTime.compareTo(b.appointmentDateTime),
      );

    // PAST:
    // Appointment date has passed OR appointment is completed.
    final pastAppointments = allAppointments
        .where(
          (a) =>
              a.appointmentDateTime.isBefore(now) ||
              a.appointmentStatus.toLowerCase() ==
                  AppointmentStatus.completed.toLowerCase(),
        )
        .toList()
      ..sort(
        (a, b) =>
            b.appointmentDateTime.compareTo(a.appointmentDateTime),
      );

    // Preserve the existing booking count.
    final activeCount = allAppointments
        .where((a) => !_isClosed(a.appointmentStatus))
        .length;

    final lowStock = app.inventory.where((i) => i.isLowStock).toList();

    Widget appointmentList(
      List<AppointmentModel> appointments, {
      required bool readOnly,
      required String emptyMessage,
    }) {
      if (appointments.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              emptyMessage,
              textAlign: TextAlign.center,
            ),
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        itemCount: appointments.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final appt = appointments[index];

          return _AppointmentCard(
            appointment: appt,
            dateText: _dateText(appt.appointmentDateTime),
            timeText: _timeText(appt.appointmentDateTime),
            readOnly: readOnly,
          );
        },
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: ivoryMist,
        appBar: AppBar(
          backgroundColor: nightBordeaux,
          foregroundColor: Colors.white,
          centerTitle: true,
          title: const Text('My schedule'),
          actions: const [OwnerActions()],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Today: ${_dateText(DateTime.now())}'),
                  Text(
                    activeCount == 1
                        ? '1 booking'
                        : '$activeCount bookings',
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const TabBar(
                labelColor: nightBordeaux,
                unselectedLabelColor: Colors.black54,
                indicatorColor: nightBordeaux,
                tabs: [
                  Tab(text: 'Upcoming'),
                  Tab(text: 'Past'),
                ],
              ),

              Expanded(
                child: TabBarView(
                  children: [
                    appointmentList(
                      upcomingAppointments,
                      readOnly: false,
                      emptyMessage:
                          'No upcoming appointments.\nNew bookings will appear here.',
                    ),
                    appointmentList(
                      pastAppointments,
                      readOnly: true,
                      emptyMessage: 'No past appointments yet.',
                    ),
                  ],
                ),
              ),

              // Existing low-stock inventory banner.
              if (lowStock.isNotEmpty) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Open the Inventory tab to restock.',
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: coolHorizon,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lowStock.length == 1
                              ? 'Low stock: ${lowStock.first.itemName} '
                                  '(${lowStock.first.itemQuantity} left)'
                              : 'Low stock: ${lowStock.first.itemName} '
                                  '(${lowStock.first.itemQuantity} left) '
                                  'and ${lowStock.length - 1} more',
                          style: const TextStyle(
                            color: nightBordeaux,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Open the Inventory tab to restock',
                          style: TextStyle(
                            color: nightBordeaux,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static bool _isClosed(String status) {
    final s = status.toLowerCase();
    return s == AppointmentStatus.cancelled || s == 'rejected';
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final String dateText;
  final String timeText;
  final bool readOnly;

  const _AppointmentCard({
    required this.appointment,
    required this.dateText,
    required this.timeText,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final status = appointment.appointmentStatus.toLowerCase();

    final closed =
        status == AppointmentStatus.cancelled || status == 'rejected';

    final confirmed = status == AppointmentStatus.confirmed;
    final completed = status == AppointmentStatus.completed;

    final provider = context.read<AppProvider>();

    final note = context.watch<AppProvider>().ownerNoteFor(
      appointment.appointmentId,
    );

    final receipt = context.watch<AppProvider>().receiptFor(
      appointment.appointmentId,
    );

    final deposit = context.watch<AppProvider>().depositFor(
      appointment.appointmentId,
    );

    final depositAmount =
        deposit?.depositAmount ??
        DepositModel.calculateMinimumDeposit(
          appointment.servicePrice ?? 0,
        );

    final depositStatus =
        deposit?.depositStatus ??
        (appointment.depositPaid
            ? DepositStatus.verified
            : DepositStatus.pending);

    final isDepositVerified =
        appointment.depositPaid || depositStatus == DepositStatus.verified;

    final isDepositForfeited = depositStatus == DepositStatus.forfeited;

    final statusLabel = status == AppointmentStatus.cancelled
        ? 'Cancelled by customer'
        : status == 'rejected'
            ? 'Rejected'
            : completed
                ? 'Completed'
                : confirmed
                    ? 'Confirmed'
                    : 'Pending';

    final depositChipText = isDepositForfeited
        ? 'Deposit forfeited'
        : isDepositVerified
            ? 'Deposit verified'
            : 'Deposit pending';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: closed ? const Color(0xFFEFEAD6) : Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$dateText, $timeText',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${appointment.customerName} | '
                      '${appointment.serviceName ?? 'Service'}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    if (appointment.customerPhone.isNotEmpty)
                      Text(
                        appointment.customerPhone,
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
              _chip(depositChipText),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            'Status: $statusLabel | Deposit (20%): '
            'RM ${depositAmount.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 12),
          ),

          if (receipt.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Receipt: $receipt',
              style: const TextStyle(fontSize: 12),
            ),
          ],

          if (note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Note: $note',
              style: const TextStyle(fontSize: 12),
            ),
          ],

          // Past appointments are read-only.
          // Existing actions remain available for upcoming appointments.
          if (!readOnly && !closed && !completed) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _actionButton(
                  label: 'Confirm',
                  selected: confirmed,
                  onPressed: () => provider.updateAppointmentStatus(
                    appointment.appointmentId,
                    AppointmentStatus.confirmed,
                  ),
                ),

                _actionButton(
                  label: 'Reject',
                  selected: false,
                  onPressed: () => provider.updateAppointmentStatus(
                    appointment.appointmentId,
                    'Rejected',
                  ),
                ),

                _actionButton(
                  label: note.isEmpty ? 'Add note' : 'Edit note',
                  selected: false,
                  onPressed: () => _editNote(context, provider, note),
                ),

                if (!isDepositVerified && !isDepositForfeited)
                  _actionButton(
                    label: 'Mark deposit paid',
                    selected: false,
                    onPressed: () =>
                        provider.markDepositPaid(appointment.appointmentId),
                  ),

                if (!isDepositForfeited)
                  _actionButton(
                    label: 'Forfeit deposit',
                    selected: false,
                    onPressed: () =>
                        provider.forfeitDeposit(appointment.appointmentId),
                  ),

                // Mark as Done appears for every confirmed appointment.
                if (confirmed)
                  _actionButton(
                    label: 'Mark as Done',
                    selected: false,
                    onPressed: () {
                      provider.updateAppointmentStatus(
                        appointment.appointmentId,
                        AppointmentStatus.completed,
                      );

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Appointment marked as completed.',
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // FR-12: The owner writes a private note for this appointment.
  Future<void> _editNote(
    BuildContext context,
    AppProvider provider,
    String current,
  ) async {
    final controller = TextEditingController(text: current);

    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Appointment note'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'For example: customer wants a short nail shape',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (saved != null) {
      provider.setOwnerNote(appointment.appointmentId, saved);
    }
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: coolHorizon,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: nightBordeaux),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: nightBordeaux,
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? coolHorizon : Colors.white,
        foregroundColor: nightBordeaux,
        side: const BorderSide(color: nightBordeaux),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(label),
    );
  }
}