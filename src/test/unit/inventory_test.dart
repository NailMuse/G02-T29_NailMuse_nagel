// src/test/unit/inventory_test.dart
// FR-07 (Inventory) and FR-14 (Low Stock Alert) unit tests.
// Each test uses its own item id because MockData.inventoryItems is shared.

import 'package:flutter_test/flutter_test.dart';
import 'package:src/models/inventory_item_model.dart';
import 'package:src/providers/app_provider.dart';

InventoryItemModel makeItem(String id, {int qty = 5, int min = 3}) {
  return InventoryItemModel(
    itemId: id,
    itemName: 'Test item',
    itemCategory: 'polish',
    itemQuantity: qty,
    itemMinThreshold: min,
    itemUnitPrice: 10.0,
    itemUpdatedAt: DateTime(2026, 12, 1),
  );
}

InventoryItemModel? findItem(AppProvider app, String id) {
  for (final item in app.inventory) {
    if (item.itemId == id) return item;
  }
  return null;
}

void main() {
  group('FR-07 Inventory', () {
    test('adding an item puts it first and notifies the screens', () {
      final app = AppProvider();
      var notified = 0;
      app.addListener(() => notified++);

      app.addInventoryItem(makeItem('T-ADD'));

      expect(app.inventory.first.itemId, 'T-ADD');
      expect(notified, 1);
    });

    test('updating the quantity saves it and sets the update time', () {
      final app = AppProvider();
      app.addInventoryItem(makeItem('T-UPD'));

      app.updateInventoryQuantity('T-UPD', 9);

      final item = findItem(app, 'T-UPD')!;
      expect(item.itemQuantity, 9);
      expect(item.itemUpdatedAt.isAfter(DateTime(2026, 12, 1)), isTrue);
    });

    test('unknown item id changes nothing', () {
      final app = AppProvider();
      final before = app.inventory.length;
      var notified = 0;
      app.addListener(() => notified++);

      app.updateInventoryQuantity('NOT-REAL', 4);

      expect(app.inventory.length, before);
      expect(notified, 0);
    });

    test('negative quantity is refused', () {
      final app = AppProvider();
      app.addInventoryItem(makeItem('T-NEG', qty: 5));

      app.updateInventoryQuantity('T-NEG', -1);

      expect(findItem(app, 'T-NEG')!.itemQuantity, 5);
    });
  });

  group('FR-14 Low stock alert', () {
    test('low when quantity is at or below the minimum', () {
      expect(makeItem('A', qty: 3, min: 3).isLowStock, isTrue);
      expect(makeItem('B', qty: 2, min: 3).isLowStock, isTrue);
      expect(makeItem('C', qty: 4, min: 3).isLowStock, isFalse);
    });

    test('restocking removes the low stock warning', () {
      final app = AppProvider();
      app.addInventoryItem(makeItem('T-LOW', qty: 2, min: 3));
      expect(findItem(app, 'T-LOW')!.isLowStock, isTrue);

      app.updateInventoryQuantity('T-LOW', 10);

      expect(findItem(app, 'T-LOW')!.isLowStock, isFalse);
    });
  });
}
