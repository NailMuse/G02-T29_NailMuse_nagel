
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/availability_provider.dart';

class OwnerAvailabilityScreen extends StatefulWidget {
  const OwnerAvailabilityScreen({super.key});

  @override
  State<OwnerAvailabilityScreen> createState() =>
      _OwnerAvailabilityScreenState();
}

class _OwnerAvailabilityScreenState
    extends State<OwnerAvailabilityScreen> {
  static const Color burgundy = Color(0xFF590019);
  static const Color cream = Color(0xFFF7F2E0);
  static const Color brown = Color(0xFF58372B);

  DateTime selectedDate = DateTime.now();
  List<String> draftSlots = [];
  bool hasChanges = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<AvailabilityProvider>();
      _loadSlots(provider);
    });
  }

  void _loadSlots(AvailabilityProvider provider) {
    setState(() {
      draftSlots = List<String>.from(
        provider.getAvailableSlots(selectedDate),
      );
      hasChanges = false;
    });
  }

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(
        const Duration(days: 365),
      ),
    );

    if (pickedDate == null || !mounted) return;

    setState(() {
      selectedDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
      );
    });

    _loadSlots(context.read<AvailabilityProvider>());
  }

  Future<void> _addTimeSlot() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 19, minute: 0),
    );

    if (pickedTime == null || !mounted) return;

    final formattedTime = pickedTime.format(context);

    if (draftSlots.contains(formattedTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This time slot already exists.'),
        ),
      );
      return;
    }

    setState(() {
      draftSlots.add(formattedTime);
      hasChanges = true;
    });

    draftSlots.sort((a, b) {
      return _convertToMinutes(a).compareTo(
        _convertToMinutes(b),
      );
    });
  }

  int _convertToMinutes(String time) {
    final parts = time.split(' ');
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

    return hour * 60 + minute;
  }

  void _removeTimeSlot(String time) {
    setState(() {
      draftSlots.remove(time);
      hasChanges = true;
    });
  }

  void _saveChanges() {
    context.read<AvailabilityProvider>().setAvailableSlots(
      selectedDate,
      draftSlots,
    );

    setState(() {
      hasChanges = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Availability updated successfully!'),
      ),
    );
  }

  void _discardChanges() {
    _loadSlots(context.read<AvailabilityProvider>());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
        title: const Text('Manage Availability'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage your appointment schedule',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: brown,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Choose a date and manage the time slots '
              'customers can book.',
              style: TextStyle(color: brown),
            ),

            const SizedBox(height: 24),

            const Text(
              'Select Date',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: brown,
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _selectDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: burgundy,
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),

            const SizedBox(height: 28),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Available Time Slots',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: brown,
                  ),
                ),

                TextButton.icon(
                  onPressed: _addTimeSlot,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Time'),
                  style: TextButton.styleFrom(
                    foregroundColor: burgundy,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (draftSlots.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No available time slots.\n'
                    'Add a time slot to get started.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: brown),
                  ),
                ),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 12,
                children: draftSlots.map((time) {
                  return Chip(
                    label: Text(time),
                    backgroundColor: Colors.white,
                    labelStyle: const TextStyle(
                      color: brown,
                      fontWeight: FontWeight.w600,
                    ),
                    deleteIcon: const Icon(
                      Icons.close,
                      size: 18,
                      color: burgundy,
                    ),
                    onDeleted: () => _removeTimeSlot(time),
                  );
                }).toList(),
              ),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: hasChanges ? _saveChanges : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: burgundy,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      burgundy.withValues(alpha: 0.3),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Save Changes'),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: hasChanges ? _discardChanges : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: burgundy,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Discard Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
