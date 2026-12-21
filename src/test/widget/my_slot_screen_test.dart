
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:src/features/auth/services/auth_service.dart';
import 'package:src/models/appointment_model.dart';
import 'package:src/providers/app_provider.dart';
import 'package:src/screens/my_slot_screen.dart';

AppointmentModel createAppointment({
  required String id,
  required String customerId,
  required String customerName,
  String status = 'confirmed',
  String? designNotes,
}) {
  return AppointmentModel(
    appointmentId: id,
    customerId: customerId,
    customerName: customerName,
    customerPhone: '0123456789',
    appointmentDateTime: DateTime(2027, 1, 15, 14),
    appointmentStatus: status,
    serviceId: 'SRV-001',
    serviceName: 'Classic Manicure',
    servicePrice: 50.0,
    designStyle: 'Minimalist',
    designColour: 'Nude',
    designReferenceUrl: '',
    designNotes: designNotes,
    depositPaid: false,
    reminderSent: false,
    appointmentCreatedAt: DateTime(2026, 12, 20),
  );
}

Widget buildTestApp(AppProvider appProvider) {
  return ChangeNotifierProvider<AppProvider>.value(
    value: appProvider,
    child: const MaterialApp(
      home: MySlotScreen(),
    ),
  );
}

void main() {
  tearDown(() {
    AuthService.currentUser = null;
  });

  testWidgets('customer sees only their own booking', (tester) async {
    AuthService.currentUser = const AuthUser(
      name: 'Test Customer',
      email: 'customer@test.com',
      phone: '0123456789',
      role: 'customer',
    );

    final provider = AppProvider();

    provider.addAppointment(
      createAppointment(
        id: 'APT-001',
        customerId: 'customer@test.com',
        customerName: 'Test Customer',
      ),
    );

    provider.addAppointment(
      createAppointment(
        id: 'APT-002',
        customerId: 'other@test.com',
        customerName: 'Other Customer',
      ),
    );

    await tester.pumpWidget(buildTestApp(provider));
    await tester.pump();

    expect(find.text('Test Customer'), findsOneWidget);
    expect(find.text('Other Customer'), findsNothing);
  });

  testWidgets('shows empty history message when customer has no bookings',
      (tester) async {
    AuthService.currentUser = const AuthUser(
      name: 'Test Customer',
      email: 'customer@test.com',
      phone: '0123456789',
      role: 'customer',
    );

    final provider = AppProvider();

    await tester.pumpWidget(buildTestApp(provider));
    await tester.pump();

    expect(
      find.text('No appointments yet.\nBook a service to get started.'),
      findsOneWidget,
    );
  });

  testWidgets('displays booking details, status, deposit and design notes',
      (tester) async {
    AuthService.currentUser = const AuthUser(
      name: 'Test Customer',
      email: 'customer@test.com',
      phone: '0123456789',
      role: 'customer',
    );

    final provider = AppProvider();

    provider.addAppointment(
      createAppointment(
        id: 'APT-003',
        customerId: 'customer@test.com',
        customerName: 'Test Customer',
        status: 'confirmed',
        designNotes: 'Please use a nude pink finish.',
      ),
    );

    await tester.pumpWidget(buildTestApp(provider));
    await tester.pump();

    expect(find.text('Test Customer'), findsOneWidget);
    expect(find.text('confirmed'), findsOneWidget);
    expect(find.text('0123456789'), findsOneWidget);
    expect(find.textContaining('Appointment:'), findsOneWidget);
    expect(find.textContaining('Deposit Pending'), findsOneWidget);
    expect(
      find.text('Notes: Please use a nude pink finish.'),
      findsOneWidget,
    );
  });
}

