import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:src/features/deposit/screens/confirm_deposit_screen.dart';
import 'package:src/features/booking/providers/booking_provider.dart';
import 'package:src/features/availability/providers/availability_provider.dart';
import 'package:src/features/design_preferences/providers/design_preferences_provider.dart';
import 'package:src/features/auth/services/auth_service.dart';
import 'package:src/models/service_model.dart';
import 'package:src/providers/app_provider.dart';

void main() {
  late AppProvider appProvider;
  late BookingProvider bookingProvider;
  late AvailabilityProvider availabilityProvider;
  late DesignPreferencesProvider designProvider;

  const testService = ServiceModel(
    serviceId: 'SVC-TEST',
    serviceName: 'Gel Manicure',
    serviceDescription: 'Test nail service',
    servicePrice: 100.0,
    serviceDurationMins: 60,
    serviceCategory: 'gel',
  );

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppProvider>.value(value: appProvider),
          ChangeNotifierProvider<BookingProvider>.value(
            value: bookingProvider,
          ),
          ChangeNotifierProvider<AvailabilityProvider>.value(
            value: availabilityProvider,
          ),
          ChangeNotifierProvider<DesignPreferencesProvider>.value(
            value: designProvider,
          ),
        ],
        child: const MaterialApp(
          home: ConfirmDepositScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> fillCustomerDetails(WidgetTester tester) async {
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Test Customer',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '0123456789',
    );
  }

  Future<void> tapConfirm(WidgetTester tester) async {
    final button = find.text('Confirm Booking');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  void prepareBooking({
    bool selectDate = true,
    bool selectTime = true,
  }) {
    bookingProvider.selectService(testService);

    if (selectDate) {
      availabilityProvider.selectDate(DateTime(2027, 1, 2));
    }

    if (selectTime) {
      availabilityProvider.selectTime('10:00 am');
    }

    designProvider.selectStyle('French');
    designProvider.selectColour('Pink');
    designProvider.selectShape('Almond');
    designProvider.updateNotes('Simple pink French nails');
  }

  setUp(() {
    AuthService.resetForTesting();

    appProvider = AppProvider();
    bookingProvider = BookingProvider();
    availabilityProvider = AvailabilityProvider();
    designProvider = DesignPreferencesProvider();
  });

  tearDown(() {
    AuthService.resetForTesting();
  });

  group('ConfirmDepositScreen rendering', () {
    testWidgets('displays no service selected message', (tester) async {
      await pumpScreen(tester);

      expect(find.text('No service selected.'), findsOneWidget);
    });

    testWidgets('displays booking summary and deposit amount',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      expect(find.text('Confirm'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Gel Manicure'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('2/1/2027'), findsOneWidget);
      expect(find.text('10:00 am'), findsOneWidget);
      expect(find.text('RM 100'), findsOneWidget);
      expect(find.text('Deposit (20%)'), findsOneWidget);
      expect(find.text('RM 20.00'), findsOneWidget);
      expect(find.text('Confirm Booking'), findsOneWidget);
    });

    testWidgets('displays deposit payment instructions',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      expect(
        find.textContaining('Pay deposit by'),
        findsOneWidget,
      );
      expect(find.textContaining('Bank Transfer'), findsOneWidget);
      expect(find.text('Deposit Receipt'), findsOneWidget);
    });

    testWidgets('displays customer details fields', (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('WhatsApp Number'), findsOneWidget);
    });

    testWidgets('displays bottom navigation destinations',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      expect(find.text('Book Now'), findsOneWidget);
      expect(find.text('My Slot'), findsOneWidget);
      expect(find.text('Nail Muse AI'), findsOneWidget);
    });
  });

  group('Customer details and validation', () {
    testWidgets('shows validation errors when customer details are empty',
        (tester) async {
      AuthService.setCurrentUserForTesting(
        const AuthUser(
          name: 'Demo Owner',
          email: 'owner@nagel.com',
          phone: '',
          role: AuthRoles.owner,
        ),
      );
      prepareBooking();

      await pumpScreen(tester);
      await tapConfirm(tester);

      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.text('Please enter your phone number'), findsOneWidget);
      expect(appProvider.appointments, isEmpty);
    });

    testWidgets('accepts valid customer details without validation errors',
        (tester) async {
      AuthService.setCurrentUserForTesting(
        const AuthUser(
          name: 'Demo Customer',
          email: 'customer@nagel.com',
          phone: '0129876543',
          role: AuthRoles.customer,
        ),
      );
      prepareBooking();

      await pumpScreen(tester);
      await fillCustomerDetails(tester);
      await tapConfirm(tester);

      expect(find.text('Please enter your name'), findsNothing);
      expect(find.text('Please enter your phone number'), findsNothing);
      expect(find.text('Booking Submitted'), findsOneWidget);
    });

    testWidgets('prefills details for a registered customer',
        (tester) async {
      AuthService.setCurrentUserForTesting(
        const AuthUser(
          name: 'Demo Customer',
          email: 'customer@nagel.com',
          phone: '0129876543',
          role: AuthRoles.customer,
        ),
      );
      prepareBooking();

      await pumpScreen(tester);

      final nameField = tester.widget<TextFormField>(
        find.byType(TextFormField).at(0),
      );
      final phoneField = tester.widget<TextFormField>(
        find.byType(TextFormField).at(1),
      );

      expect(nameField.controller!.text, 'Demo Customer');
      expect(phoneField.controller!.text, '0129876543');
    });
  });

  group('Receipt attachment', () {
    testWidgets('opens receipt upload options', (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      await tester.ensureVisible(find.text('Upload receipt'));
      await tester.tap(find.text('Upload receipt'));
      await tester.pumpAndSettle();

      expect(
        find.text('Upload deposit receipt (demo)'),
        findsOneWidget,
      );
      expect(find.text('Choose from gallery'), findsOneWidget);
      expect(find.text('Take a photo'), findsOneWidget);
      expect(find.text('Choose a PDF'), findsOneWidget);
    });

    testWidgets('attaches a gallery receipt demo filename',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      await tester.ensureVisible(find.text('Upload receipt'));
      await tester.tap(find.text('Upload receipt'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(find.text('Change receipt'), findsOneWidget);
      expect(find.textContaining('Receipt attached: receipt_'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
    });

    testWidgets('attaches a camera receipt demo filename',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      await tester.ensureVisible(find.text('Upload receipt'));
      await tester.tap(find.text('Upload receipt'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Take a photo'));
      await tester.pumpAndSettle();

      expect(find.text('Change receipt'), findsOneWidget);
      expect(find.textContaining('Receipt attached: receipt_'), findsOneWidget);
    });

    testWidgets('attaches a PDF receipt demo filename',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      await tester.ensureVisible(find.text('Upload receipt'));
      await tester.tap(find.text('Upload receipt'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose a PDF'));
      await tester.pumpAndSettle();

      expect(find.text('Change receipt'), findsOneWidget);
      expect(find.textContaining('Receipt attached: receipt_'), findsOneWidget);
      expect(find.textContaining('.pdf'), findsOneWidget);
    });

    testWidgets('removes an attached receipt', (tester) async {
      prepareBooking();

      await pumpScreen(tester);

      await tester.ensureVisible(find.text('Upload receipt'));
      await tester.tap(find.text('Upload receipt'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose a PDF'));
      await tester.pumpAndSettle();

      expect(find.text('Remove'), findsOneWidget);

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.text('Upload receipt'), findsOneWidget);
      expect(find.text('Change receipt'), findsNothing);
      expect(find.textContaining('Receipt attached:'), findsNothing);
    });
  });

  group('Guest booking flow', () {
    testWidgets('asks guest to register before booking',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);
      await fillCustomerDetails(tester);
      await tapConfirm(tester);

      expect(find.text('Please register to book'), findsOneWidget);
      expect(
        find.textContaining('To book an appointment'),
        findsOneWidget,
      );
      expect(find.text('Not now'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
      expect(appProvider.appointments, isEmpty);
    });

    testWidgets('allows guest to dismiss registration prompt',
        (tester) async {
      prepareBooking();

      await pumpScreen(tester);
      await fillCustomerDetails(tester);
      await tapConfirm(tester);

      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(find.text('Please register to book'), findsNothing);
      expect(appProvider.appointments, isEmpty);
    });
  });

  group('Booking submission', () {
    testWidgets('shows missing appointment information message',
        (tester) async {
      AuthService.setCurrentUserForTesting(
        const AuthUser(
          name: 'Demo Customer',
          email: 'customer@nagel.com',
          phone: '0129876543',
          role: AuthRoles.customer,
        ),
      );
      prepareBooking(selectDate: false, selectTime: false);

      await pumpScreen(tester);
      await fillCustomerDetails(tester);
      await tapConfirm(tester);

      expect(
        find.text('Missing appointment information.'),
        findsOneWidget,
      );
      expect(appProvider.appointments, isEmpty);
    });

    testWidgets('successfully creates an appointment',
        (tester) async {
      AuthService.setCurrentUserForTesting(
        const AuthUser(
          name: 'Demo Customer',
          email: 'customer@nagel.com',
          phone: '0129876543',
          role: AuthRoles.customer,
        ),
      );
      prepareBooking();

      await pumpScreen(tester);
      await fillCustomerDetails(tester);
      await tapConfirm(tester);

      expect(appProvider.appointments.length, 1);

      final appointment = appProvider.appointments.first;

      expect(appointment.customerId, 'customer@nagel.com');
      expect(appointment.customerName, 'Test Customer');
      expect(appointment.customerPhone, '0123456789');
      expect(appointment.serviceId, 'SVC-TEST');
      expect(appointment.serviceName, 'Gel Manicure');
      expect(appointment.servicePrice, 100.0);
      expect(appointment.appointmentStatus, 'Pending');
      expect(appointment.depositPaid, isFalse);
      expect(appointment.reminderSent, isFalse);
      expect(appointment.designStyle, 'French');
      expect(appointment.designColour, 'Pink');
      expect(appointment.designNotes, 'Simple pink French nails');
      expect(
        appointment.appointmentDateTime,
        DateTime(2027, 1, 2, 10, 0),
      );

      expect(find.text('Booking Submitted'), findsOneWidget);
      expect(
        find.textContaining('Status: Pending Confirmation'),
        findsOneWidget,
      );
    });

    testWidgets('saves attached receipt with the appointment',
        (tester) async {
      AuthService.setCurrentUserForTesting(
        const AuthUser(
          name: 'Demo Customer',
          email: 'customer@nagel.com',
          phone: '0129876543',
          role: AuthRoles.customer,
        ),
      );
      prepareBooking();

      await pumpScreen(tester);
      await fillCustomerDetails(tester);

      await tester.ensureVisible(find.text('Upload receipt'));
      await tester.tap(find.text('Upload receipt'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose a PDF'));
      await tester.pumpAndSettle();

      await tapConfirm(tester);

      expect(appProvider.appointments.length, 1);

      final appointmentId =
          appProvider.appointments.first.appointmentId;

      expect(appProvider.receiptFor(appointmentId), endsWith('.pdf'));
      expect(find.text('Booking Submitted'), findsOneWidget);
    });
  });
}
