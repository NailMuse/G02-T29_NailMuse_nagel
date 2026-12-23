import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:src/features/auth/screens/login_screen.dart';
import 'package:src/features/auth/screens/register_screen.dart';
import 'package:src/features/auth/services/auth_service.dart';
import 'package:src/features/availability/providers/availability_provider.dart';
import 'package:src/features/booking/providers/booking_provider.dart';
import 'package:src/providers/app_provider.dart';
import 'package:src/features/service_catalogue/providers/catalogue_provider.dart';
import 'package:src/screens/customer_dashboard_screen.dart';
import 'package:src/screens/owner_shell_screen.dart';

void main() {
  late AppProvider appProvider;
  late BookingProvider bookingProvider;
  late AvailabilityProvider availabilityProvider;

  Future<void> pumpLoginScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppProvider>.value(value: appProvider),
          ChangeNotifierProvider<CatalogueProvider>(
            create: (_) => CatalogueProvider(appProvider),
          ),
          ChangeNotifierProvider<BookingProvider>.value(
            value: bookingProvider,
          ),
          ChangeNotifierProvider<AvailabilityProvider>.value(
            value: availabilityProvider,
          ),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> enterCredentials(
    WidgetTester tester, {
    required String email,
    required String password,
  }) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      email,
    );

    await tester.enterText(
      find.descendant(of: find.widgetWithText(TextFormField, 'Password'), matching: find.byType(EditableText)),
      password,
    );
  }

  setUp(() {
    appProvider = AppProvider();
    bookingProvider = BookingProvider();
    availabilityProvider = AvailabilityProvider();

    AuthService.logout();
    // Fake login (no Firebase / internet in CI): two demo accounts only.
    AuthService.loginOverride = (email, password) async {
      final e = email.trim().toLowerCase();
      if (e == 'owner@nagel.com' && password == 'owner123') {
        return const AuthUser(
          name: 'Michelle',
          email: 'owner@nagel.com',
          phone: '0123456789',
          role: AuthRoles.owner,
        );
      }
      if (e == 'customer@nagel.com' && password == 'customer123') {
        return const AuthUser(
          name: 'Demo Customer',
          email: 'customer@nagel.com',
          phone: '0129876543',
          role: AuthRoles.customer,
        );
      }
      return null;
    };
  });

  tearDown(() {
    AuthService.loginOverride = null;
    AuthService.logout();
  });

  group('LoginScreen rendering', () {
    testWidgets('displays login form and navigation options',
        (tester) async {
      await pumpLoginScreen(tester);

      expect(find.text('Log In'), findsOneWidget);
      expect(find.text('Continue as guest'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('New customer?'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
      expect(find.byIcon(Icons.spa), findsOneWidget);
    });

    testWidgets('password is hidden by default', (tester) async {
      await pumpLoginScreen(tester);

            expect(find.byTooltip('Show password'), findsOneWidget);
    });

    testWidgets('toggles password visibility', (tester) async {
      await pumpLoginScreen(tester);

      expect(find.byTooltip('Show password'), findsOneWidget);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Hide password'), findsOneWidget);

      await tester.tap(find.byTooltip('Hide password'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Show password'), findsOneWidget);
    });
  });

  group('LoginScreen validation', () {
    testWidgets('shows required email and password errors',
        (tester) async {
      await pumpLoginScreen(tester);

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);
    });

    testWidgets('shows error for invalid email format',
        (tester) async {
      await pumpLoginScreen(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'invalid-email',
      );

      await tester.enterText(
        find.descendant(of: find.widgetWithText(TextFormField, 'Password'), matching: find.byType(EditableText)),
        'password123',
      );

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a real email'), findsOneWidget);
    });
  });

  group('LoginScreen authentication', () {
    testWidgets('shows error for incorrect credentials',
        (tester) async {
      await pumpLoginScreen(tester);

      await enterCredentials(
        tester,
        email: 'wrong@nagel.com',
        password: 'wrongpassword',
      );

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(find.text('Wrong email or password'), findsOneWidget);
      expect(AuthService.currentUser, isNull);
    });

    testWidgets('successfully logs in as customer',
        (tester) async {
      await pumpLoginScreen(tester);

      await enterCredentials(
        tester,
        email: 'customer@nagel.com',
        password: 'customer123',
      );

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(AuthService.currentUser, isNotNull);
      expect(AuthService.currentUser!.isOwner, isFalse);
      expect(
        AuthService.currentUser!.email,
        'customer@nagel.com',
      );
      expect(find.byType(CustomerDashboardScreen), findsOneWidget);
    });

    testWidgets('successfully logs in as owner',
        (tester) async {
      await pumpLoginScreen(tester);

      await enterCredentials(
        tester,
        email: 'owner@nagel.com',
        password: 'owner123',
      );

      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      expect(AuthService.currentUser, isNotNull);
      expect(AuthService.currentUser!.isOwner, isTrue);
      expect(
        AuthService.currentUser!.email,
        'owner@nagel.com',
      );
      expect(find.byType(OwnerShellScreen), findsOneWidget);
    });
  });

  group('LoginScreen navigation', () {
    testWidgets('continues as guest without authentication',
        (tester) async {
      await pumpLoginScreen(tester);

      await tester.tap(find.text('Continue as guest'));
      await tester.pumpAndSettle();

      expect(AuthService.currentUser, isNull);
      expect(AuthService.ownerPreview.value, isFalse);
      expect(find.byType(CustomerDashboardScreen), findsOneWidget);
    });

    testWidgets('navigates to registration screen',
        (tester) async {
      await pumpLoginScreen(tester);

      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
    });
  });
}








