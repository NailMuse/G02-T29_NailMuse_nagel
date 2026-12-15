import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/services/auth_service.dart';
import '../features/availability/providers/availability_provider.dart';
import '../features/booking/providers/booking_provider.dart';
import '../features/design_preferences/providers/design_preferences_provider.dart';
import '../models/appointment_model.dart';
import '../models/deposit_model.dart';
import '../models/enums.dart';
import '../providers/app_provider.dart';
import 'customer_dashboard_screen.dart';
import 'my_slot_screen.dart';

class ConfirmDepositScreen extends StatefulWidget {
  const ConfirmDepositScreen({super.key});

  @override
  State<ConfirmDepositScreen> createState() =>
      _ConfirmDepositScreenState();
}

class _ConfirmDepositScreenState
    extends State<ConfirmDepositScreen> {
  static const Color burgundy =
      Color(0xFF590019);

  static const Color cream =
      Color(0xFFF7F2E0);

  final _formKey =
      GlobalKey<FormState>();

  final _nameController =
      TextEditingController();

  final _phoneController =
      TextEditingController();

  bool _submitting = false;

  // FR-11 (BR-13): Customer acknowledgement of the 48-hour deposit policy.
  bool _agreedToPolicy = false;

  // Name of the receipt the customer attached (null = none yet).
  String? _receiptName;

  @override
  void initState() {
    super.initState();
    // A registered customer does not need to type name and phone again.
    final user = AuthService.currentUser;
    if (user != null && !user.isOwner) {
      _nameController.text = user.name;
      _phoneController.text = user.phone;
    }
  }

  // Upload receipt (FR-11).
  // DEMO: no real file is picked yet. A real file picker can be added later.
  Future<void> _pickReceipt() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Upload deposit receipt (demo)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Choose a PDF'),
              onTap: () => Navigator.pop(sheetContext, 'pdf'),
            ),
          ],
        ),
      ),
    );

    if (choice == null || !mounted) return;

    final stamp = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      _receiptName = choice == 'pdf'
          ? 'receipt_$stamp.pdf'
          : 'receipt_$stamp.jpg';
    });
  }

  // A guest must register (or log in) before booking.
  Future<void> _askToRegister() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Please register to book'),
        content: const Text(
          'You can look around as a guest. '
          'To book an appointment, please register or log in first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'later'),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'login'),
            child: const Text('Log in'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'register'),
            child: const Text('Register'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (choice == 'register') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const RegisterScreen()),
      );
    } else if (choice == 'login') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  DateTime _combineDateAndTime(
    DateTime date,
    String time,
  ) {
    final parts = time.trim().split(' ');
    final timeParts = parts[0].split(':');

    int hour =
        int.parse(timeParts[0]);

    final minute =
        int.parse(timeParts[1]);

    if (parts.length > 1) {
      final period =
          parts[1].toLowerCase();

      if (period == 'pm' &&
          hour != 12) {
        hour += 12;
      }

      if (period == 'am' &&
          hour == 12) {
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

  Future<void> _confirmBooking() async {
    if (AuthService.currentUser == null) {
      await _askToRegister();
      return;
    }

    if (!_formKey.currentState!
        .validate()) {
      return;
    }

    if (!_agreedToPolicy) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please agree to the 48-hour deposit and cancellation policy.',
          ),
        ),
      );
      return;
    }

    final booking =
        context.read<BookingProvider>();

    final availability =
        context.read<
            AvailabilityProvider>();

    final design =
        context.read<
            DesignPreferencesProvider>();

    final app =
        context.read<AppProvider>();

    final service =
        booking.selectedService;

    final date =
        availability.selectedDate;

    final time =
        availability.selectedTime;

    if (service == null ||
        date == null ||
        time == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Missing appointment information.',
          ),
        ),
      );

      return;
    }

    setState(() {
      _submitting = true;
    });

    try {
      final depositAmount =
          DepositModel.calculateMinimumDeposit(
        service.servicePrice,
      );

      final appointment =
          AppointmentModel(
        appointmentId:
            'APT-${DateTime.now().millisecondsSinceEpoch}',

        customerId:
            AuthService.currentUser?.email ??
                'CUSTOMER-001',

        customerName:
            _nameController.text.trim(),

        customerPhone:
            _phoneController.text.trim(),

        appointmentDateTime:
            _combineDateAndTime(
          date,
          time,
        ),

        appointmentStatus:
            AppointmentStatus.pending,

        serviceId:
            service.serviceId,

        serviceName:
            service.serviceName,

        servicePrice:
            service.servicePrice,

        designStyle:
            design.selectedStyle,

        designColour:
            design.colourForBooking,

        designReferenceUrl:
            design
                    .referenceImageUrl
                    .isEmpty
                ? null
                : design
                    .referenceImageUrl,

        designNotes:
            design.designNotes
                    .isEmpty
                ? null
                : design.designNotes,

        depositPaid: false,
        reminderSent: false,

        appointmentCreatedAt:
            DateTime.now(),
      );

      app.addAppointment(
        appointment,
      );

      if (_receiptName != null) {
        app.setReceipt(appointment.appointmentId, _receiptName!);
      }

      app.recordDeposit(
        DepositModel(
          depositId:
              'DEP-${appointment.appointmentId}',
          appointmentId:
              appointment.appointmentId,
          userId:
              appointment.customerId,
          depositAmount:
              depositAmount,
          depositStatus:
              DepositStatus.pending,
          receiptImageUrl:
              _receiptName,
          depositUpdatedAt:
              DateTime.now(),
        ),
      );

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) =>
            AlertDialog(
          title: const Text(
            'Booking Submitted',
          ),
          content: const Text(
            'Your appointment has been booked successfully.\n\n'
            'Status: Pending Confirmation',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                    context);

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const MySlotScreen(),
                  ),
                  (_) => false,
                );
              },
              child:
                  const Text(
                'OK',
              ),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking =
        context.watch<BookingProvider>();

    final availability =
        context.watch<
            AvailabilityProvider>();

    final service =
        booking.selectedService;

    if (service == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'No service selected.',
          ),
        ),
      );
    }

    final deposit =
        DepositModel.calculateMinimumDeposit(
      service.servicePrice,
    );

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: burgundy,
        foregroundColor:
            Colors.white,
        centerTitle: true,
        title: const Text(
          'Confirm',
          style: TextStyle(
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.all(
            20,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment
                    .start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Services'),
                        Text(service.serviceName),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Date'),
                        Text(
                          '${availability.selectedDate?.day}/${availability.selectedDate?.month}/${availability.selectedDate?.year}',
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Time'),
                        Text(
                          availability.selectedTime ?? '',
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Price'),
                        Text(
                          'RM ${service.servicePrice.toStringAsFixed(0)}',
                        ),
                      ],
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      child: Divider(),
                    ),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Deposit (20%)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'RM ${deposit.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF80AEE8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      color: Colors.white,
                    ),

                    const SizedBox(width: 16),

                    const Expanded(
                      child: Text(
                        'Pay deposit by\n'
                        'QR or Bank Transfer\n'
                        'upload receipt here',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 24,
              ),

              TextFormField(
                controller:
                    _nameController,
                decoration:
                    const InputDecoration(
                  hintText: 'Full Name',
                  border: UnderlineInputBorder(),
                ),
                validator:
                    (value) {
                  if (value ==
                          null ||
                      value
                          .trim()
                          .isEmpty) {
                    return 'Please enter your name';
                  }

                  return null;
                },
              ),

              const SizedBox(
                height: 16,
              ),

              TextFormField(
                controller:
                    _phoneController,
                keyboardType:
                    TextInputType
                        .phone,
                decoration:
                    const InputDecoration(
                  hintText: 'WhatsApp Number',
                  border: UnderlineInputBorder(),
                ),
                validator:
                    (value) {
                  if (value ==
                          null ||
                      value
                          .trim()
                          .isEmpty) {
                    return 'Please enter your phone number';
                  }

                  return null;
                },
              ),

              const SizedBox(
                height: 24,
              ),

              const Text(
                'Deposit Receipt',
                style: TextStyle(
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              OutlinedButton(
                onPressed: _pickReceipt,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: burgundy,
                  minimumSize:
                      const Size(double.infinity, 50),
                  shape: const StadiumBorder(),
                  side: const BorderSide(
                    color: burgundy,
                    width: 1.5,
                  ),
                ).copyWith(
                  backgroundColor: const WidgetStatePropertyAll(
                    Colors.white,
                  ),
                ),
                child: Text(
                  _receiptName == null ? 'Upload receipt' : 'Change receipt',
                  style: const TextStyle(
                    color: burgundy,
                  ),
                ),
              ),

              if (_receiptName != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF3F6B4C),
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Receipt attached: $_receiptName',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _receiptName = null),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                ),

              const SizedBox(
                height: 16,
              ),

              CheckboxListTile(
                value: _agreedToPolicy,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: burgundy,
                title: const Text(
                  'I understand a minimum 20% deposit is paid externally '
                  'and cancellations within 48 hours forfeit the deposit.',
                  style: TextStyle(fontSize: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _agreedToPolicy = value ?? false;
                  });
                },
              ),

              const SizedBox(
                height: 16,
              ),

              SizedBox(
                width:
                    double.infinity,
                height: 50,
                child:
                    ElevatedButton(
                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        burgundy,
                    foregroundColor:
                        Colors.white,
                  ),
                  onPressed:
                      _submitting
                          ? null
                          : _confirmBooking,
                  child: _submitting
                      ? const CircularProgressIndicator(
                          color: Colors
                              .white,
                        )
                      : const Text(
                          'Confirm Booking',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDCE8F8),
        selectedIndex: 0,
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const CustomerDashboardScreen(),
                ),
                (_) => false,
              );
              break;

            case 1:
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const MySlotScreen(),
                ),
                (_) => false,
              );
              break;

            case 2:
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const NailMuseAiPlaceholder(),
                ),
                (_) => false,
              );
              break;
          }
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