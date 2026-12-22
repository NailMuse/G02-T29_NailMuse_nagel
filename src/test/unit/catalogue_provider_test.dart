import 'package:flutter_test/flutter_test.dart';
import 'package:src/features/service_catalogue/providers/catalogue_provider.dart';
import 'package:src/providers/app_provider.dart';
import 'package:src/models/service_model.dart';

void main() {
  late AppProvider appProvider;
  late CatalogueProvider catalogueProvider;

  const manicure = ServiceModel(
    serviceId: 'SVC-001',
    serviceName: 'Basic Manicure',
    serviceDescription: 'Basic nail care',
    servicePrice: 50.0,
    serviceDurationMins: 45,
    serviceCategory: 'Manicure',
  );

  const gelManicure = ServiceModel(
    serviceId: 'SVC-002',
    serviceName: 'Gel Manicure',
    serviceDescription: 'Long-lasting gel polish',
    servicePrice: 80.0,
    serviceDurationMins: 60,
    serviceCategory: 'Manicure',
  );

  const pedicure = ServiceModel(
    serviceId: 'SVC-003',
    serviceName: 'Basic Pedicure',
    serviceDescription: 'Basic foot and nail care',
    servicePrice: 60.0,
    serviceDurationMins: 50,
    serviceCategory: 'Pedicure',
  );

  setUp(() {
    appProvider = AppProvider();
    catalogueProvider = CatalogueProvider(appProvider);

    // Remove mock services so each test starts with a predictable list.
    for (final service in List<ServiceModel>.from(appProvider.services)) {
      appProvider.removeService(service.serviceId);
    }

    appProvider.addService(manicure);
    appProvider.addService(gelManicure);
    appProvider.addService(pedicure);
  });

  group('CatalogueProvider initial state', () {
    test('selected category defaults to all', () {
      expect(catalogueProvider.selectedCategory, 'all');
    });

    test('services returns all services from AppProvider', () {
      expect(catalogueProvider.services, hasLength(3));
    });

    test('filteredServices returns all services by default', () {
      expect(catalogueProvider.filteredServices, hasLength(3));
    });
  });

  group('Category filtering', () {
    test('selectCategory updates selected category', () {
      catalogueProvider.selectCategory('Manicure');

      expect(catalogueProvider.selectedCategory, 'Manicure');
    });

    test('filters services by selected category', () {
      catalogueProvider.selectCategory('Manicure');

      expect(catalogueProvider.filteredServices, hasLength(2));
      expect(
        catalogueProvider.filteredServices.every(
          (service) => service.serviceCategory == 'Manicure',
        ),
        true,
      );
    });

    test('filters pedicure services correctly', () {
      catalogueProvider.selectCategory('Pedicure');

      expect(catalogueProvider.filteredServices, hasLength(1));
      expect(
        catalogueProvider.filteredServices.first.serviceName,
        'Basic Pedicure',
      );
    });

    test('selecting all restores every service', () {
      catalogueProvider.selectCategory('Manicure');
      catalogueProvider.selectCategory('all');

      expect(catalogueProvider.filteredServices, hasLength(3));
    });

    test('unknown category returns an empty list', () {
      catalogueProvider.selectCategory('Unknown');

      expect(catalogueProvider.filteredServices, isEmpty);
    });

    test('category matching is case-sensitive', () {
      catalogueProvider.selectCategory('manicure');

      expect(catalogueProvider.filteredServices, isEmpty);
    });
  });

  group('Service management', () {
    test('addService adds service to AppProvider', () {
      const newService = ServiceModel(
        serviceId: 'SVC-004',
        serviceName: 'Nail Art',
        serviceDescription: 'Custom nail art',
        servicePrice: 100.0,
        serviceDurationMins: 90,
        serviceCategory: 'Nail Art',
      );

      catalogueProvider.addService(newService);

      expect(
        catalogueProvider.services.any(
          (service) => service.serviceId == 'SVC-004',
        ),
        true,
      );
    });

    test('updateService updates existing service', () {
      const updated = ServiceModel(
        serviceId: 'SVC-001',
        serviceName: 'Premium Manicure',
        serviceDescription: 'Premium nail care',
        servicePrice: 90.0,
        serviceDurationMins: 75,
        serviceCategory: 'Manicure',
      );

      catalogueProvider.updateService(updated);

      final result = catalogueProvider.services.firstWhere(
        (service) => service.serviceId == 'SVC-001',
      );

      expect(result.serviceName, 'Premium Manicure');
      expect(result.servicePrice, 90.0);
      expect(result.serviceDurationMins, 75);
    });

    test('updateService does not add a service with unknown ID', () {
      const unknown = ServiceModel(
        serviceId: 'UNKNOWN',
        serviceName: 'Unknown Service',
        serviceDescription: 'Not registered',
        servicePrice: 10.0,
        serviceDurationMins: 15,
        serviceCategory: 'Other',
      );

      final initialCount = catalogueProvider.services.length;
      catalogueProvider.updateService(unknown);

      expect(catalogueProvider.services, hasLength(initialCount));
    });

    test('removeService removes service by ID', () {
      catalogueProvider.removeService('SVC-001');

      expect(
        catalogueProvider.services.any(
          (service) => service.serviceId == 'SVC-001',
        ),
        false,
      );
      expect(catalogueProvider.services, hasLength(2));
    });

    test('removeService with unknown ID leaves services unchanged', () {
      final initialCount = catalogueProvider.services.length;

      catalogueProvider.removeService('UNKNOWN');

      expect(catalogueProvider.services, hasLength(initialCount));
    });

    test('adding service updates filtered results', () {
      catalogueProvider.selectCategory('Nail Art');

      catalogueProvider.addService(
        const ServiceModel(
          serviceId: 'SVC-005',
          serviceName: 'Custom Art',
          serviceDescription: 'Custom nail art',
          servicePrice: 120.0,
          serviceDurationMins: 90,
          serviceCategory: 'Nail Art',
        ),
      );

      expect(catalogueProvider.filteredServices, hasLength(1));
      expect(
        catalogueProvider.filteredServices.first.serviceName,
        'Custom Art',
      );
    });
  });

  group('Change notifications', () {
    test('selectCategory notifies listeners', () {
      var notifications = 0;
      catalogueProvider.addListener(() => notifications++);

      catalogueProvider.selectCategory('Manicure');

      expect(notifications, 1);
    });

    test('addService notifies listeners', () {
      var notifications = 0;
      catalogueProvider.addListener(() => notifications++);

      catalogueProvider.addService(
        const ServiceModel(
          serviceId: 'SVC-006',
          serviceName: 'Test Service',
          serviceDescription: 'Test description',
          servicePrice: 30.0,
          serviceDurationMins: 30,
          serviceCategory: 'Test',
        ),
      );

      expect(notifications, 1);
    });

    test('updateService notifies listeners', () {
      var notifications = 0;
      catalogueProvider.addListener(() => notifications++);

      catalogueProvider.updateService(
        const ServiceModel(
          serviceId: 'SVC-001',
          serviceName: 'Updated Manicure',
          serviceDescription: 'Updated description',
          servicePrice: 70.0,
          serviceDurationMins: 60,
          serviceCategory: 'Manicure',
        ),
      );

      expect(notifications, 1);
    });

    test('removeService notifies listeners', () {
      var notifications = 0;
      catalogueProvider.addListener(() => notifications++);

      catalogueProvider.removeService('SVC-001');

      expect(notifications, 1);
    });
  });
}


