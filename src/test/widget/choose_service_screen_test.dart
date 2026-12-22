import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:src/features/booking/screens/choose_service_screen.dart';
import 'package:src/features/booking/providers/booking_provider.dart';
import 'package:src/features/booking/widgets/booking_service_card.dart';
import 'package:src/features/service_catalogue/widgets/service_card.dart';
import 'package:src/models/service_model.dart';
import 'package:src/providers/app_provider.dart';

void main() {
  late AppProvider appProvider;
  late BookingProvider bookingProvider;

  ServiceModel makeService({
    String id = 'service_1',
    String name = 'Classic Gel Manicure',
    String description = 'A beautiful gel manicure.',
    double price = 50,
    int duration = 60,
    String category = 'gel',
  }) {
    return ServiceModel(
      serviceId: id,
      serviceName: name,
      serviceDescription: description,
      servicePrice: price,
      serviceDurationMins: duration,
      serviceCategory: category,
    );
  }

  Future<void> pumpChooseService(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppProvider>.value(value: appProvider),
          ChangeNotifierProvider<BookingProvider>.value(
            value: bookingProvider,
          ),
        ],
        child: const MaterialApp(
          home: ChooseServiceScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    appProvider = AppProvider();
    bookingProvider = BookingProvider();

    appProvider.services.clear();
    appProvider.services.addAll([
      makeService(),
      makeService(
        id: 'service_2',
        name: 'Gel Extensions',
        category: 'extensions',
        price: 100,
      ),
      makeService(
        id: 'service_3',
        name: 'Nail Art Add-on',
        category: 'addon',
        price: 20,
      ),
    ]);
  });

  tearDown(() {
    appProvider.services.clear();
  });

  group('ChooseServiceScreen', () {
    testWidgets('displays screen title and category filters',
        (tester) async {
      await pumpChooseService(tester);

      expect(find.text('Choose Service'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Gel Manicure'), findsOneWidget);
      expect(find.text('Extensions'), findsOneWidget);
      expect(find.text('Add-ons'), findsNWidgets(2));
      expect(find.text('Removal'), findsOneWidget);
      expect(find.text('Henna'), findsOneWidget);
    });

    testWidgets('displays services grouped by category',
        (tester) async {
      await pumpChooseService(tester);

      expect(find.text('Classic Gel Manicure'), findsWidgets);
      expect(find.text('Classic Gel Extensions'), findsOneWidget);
      expect(find.text('Add-ons'), findsWidgets);
      expect(find.text('RM 50'), findsOneWidget);
      expect(find.text('RM 100'), findsOneWidget);
    });

    testWidgets('filters services by gel category', (tester) async {
      await pumpChooseService(tester);

      await tester.tap(find.text('Gel Manicure'));
      await tester.pumpAndSettle();

      expect(find.text('Classic Gel Manicure'), findsNWidgets(2));
      expect(find.text('Gel Extensions'), findsNothing);
      expect(find.text('Nail Art Add-on'), findsNothing);
    });

    testWidgets('filters services by extensions category',
        (tester) async {
      await pumpChooseService(tester);

      await tester.tap(find.text('Extensions'));
      await tester.pumpAndSettle();

      expect(find.text('Gel Extensions'), findsOneWidget);
      expect(find.text('Classic Gel Manicure'), findsNothing);
      expect(find.text('Nail Art Add-on'), findsNothing);
    });

    testWidgets('shows empty message when no services exist',
        (tester) async {
      appProvider.services.clear();

      await pumpChooseService(tester);

      expect(find.text('No services available.'), findsOneWidget);
    });

    testWidgets('shows empty message for category without services',
        (tester) async {
      appProvider.services.removeWhere(
        (service) => service.serviceCategory == 'gel',
      );

      await pumpChooseService(tester);

      await tester.tap(find.text('Gel Manicure'));
      await tester.pumpAndSettle();

      expect(find.text('No services available.'), findsOneWidget);
    });

    testWidgets('Next button is disabled before selecting a service',
        (tester) async {
      await pumpChooseService(tester);

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Next: Choose Date'),
      );

      expect(button.onPressed, isNull);
    });

    testWidgets('selecting a service updates the booking provider',
        (tester) async {
      await pumpChooseService(tester);

      await tester.tap(find.text('Select').first);
      await tester.pumpAndSettle();

      expect(bookingProvider.hasSelectedService, isTrue);
      expect(
        bookingProvider.selectedService?.serviceName,
        'Classic Gel Manicure',
      );
    });

    testWidgets('Next button becomes enabled after selecting a service',
        (tester) async {
      await pumpChooseService(tester);

      await tester.tap(find.text('Select').first);
      await tester.pumpAndSettle();

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Next: Choose Date'),
      );

      expect(button.onPressed, isNotNull);
    });
  });

  group('BookingServiceCard', () {
    testWidgets('displays service information and Select button',
        (tester) async {
      final service = makeService();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingServiceCard(
              service: service,
              isSelected: false,
              onSelect: () {},
            ),
          ),
        ),
      );

      expect(find.text('Classic Gel Manicure'), findsOneWidget);
      expect(find.text('A beautiful gel manicure.'), findsOneWidget);
      expect(find.text('RM 50'), findsOneWidget);
      expect(find.text('Select'), findsOneWidget);
      expect(find.byIcon(Icons.spa), findsOneWidget);
    });

    testWidgets('shows Selected when service is selected',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingServiceCard(
              service: makeService(),
              isSelected: true,
              onSelect: () {},
            ),
          ),
        ),
      );

      expect(find.text('Selected'), findsOneWidget);
      expect(find.text('Select'), findsNothing);
    });

    testWidgets('calls onSelect when Select button is tapped',
        (tester) async {
      var selected = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingServiceCard(
              service: makeService(),
              isSelected: false,
              onSelect: () => selected = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Select'));
      await tester.pump();

      expect(selected, isTrue);
    });

    testWidgets('calls onSelect when card body is tapped',
        (tester) async {
      var selected = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingServiceCard(
              service: makeService(),
              isSelected: false,
              onSelect: () => selected = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('A beautiful gel manicure.'));
      await tester.pump();

      expect(selected, isTrue);
    });
  });

  group('ServiceCard', () {
    testWidgets('displays service name, description and standard price',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceCard(
              service: makeService(
                description: 'A simple manicure.',
                price: 75,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Classic Gel Manicure'), findsOneWidget);
      expect(find.text('A simple manicure.'), findsOneWidget);
      expect(find.text('RM75'), findsOneWidget);
    });

    testWidgets('displays price range from description',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceCard(
              service: makeService(
                description: 'Nail extensions. Price range: RM80-RM120',
                price: 100,
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('RM80'), findsOneWidget);
      expect(find.textContaining('RM120'), findsOneWidget);
    });

    testWidgets('shows edit and delete buttons when callbacks exist',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceCard(
              service: makeService(),
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.byTooltip('Edit service'), findsOneWidget);
      expect(find.byTooltip('Delete service'), findsOneWidget);
    });

    testWidgets('does not show edit and delete buttons without callbacks',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceCard(
              service: makeService(),
            ),
          ),
        ),
      );

      expect(find.byTooltip('Edit service'), findsNothing);
      expect(find.byTooltip('Delete service'), findsNothing);
    });

    testWidgets('calls edit and delete callbacks', (tester) async {
      var edited = false;
      var deleted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ServiceCard(
              service: makeService(),
              onEdit: () => edited = true,
              onDelete: () => deleted = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Edit service'));
      await tester.pump();

      await tester.tap(find.byTooltip('Delete service'));
      await tester.pump();

      expect(edited, isTrue);
      expect(deleted, isTrue);
    });
  });
}



