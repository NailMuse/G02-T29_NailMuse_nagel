import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:src/features/inventory/screens/inventory_screen.dart';
import 'package:src/models/enums.dart';
import 'package:src/models/inventory_item_model.dart';
import 'package:src/providers/app_provider.dart';

void main() {
  late AppProvider provider;

  InventoryItemModel makeItem({
    String id = 'inv_1',
    String name = 'Gel Base Coat',
    String category = InventoryCategory.polish,
    int quantity = 10,
    int minThreshold = 3,
    double price = 15.50,
  }) {
    return InventoryItemModel(
      itemId: id,
      itemName: name,
      itemCategory: category,
      itemQuantity: quantity,
      itemMinThreshold: minThreshold,
      itemUnitPrice: price,
      itemUpdatedAt: DateTime(2026, 12, 22),
    );
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: InventoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openAddSheet(WidgetTester tester) async {
    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
  }

  Future<void> enterField(
    WidgetTester tester,
    String label,
    String value,
  ) async {
    await tester.enterText(find.widgetWithText(TextFormField, label), value);
  }

  setUp(() {
    provider = AppProvider();
    // Reset shared mock inventory before every test.
    provider.inventory.clear();
  });

  tearDown(() {
    provider.inventory.clear();
  });

  group('InventoryScreen rendering', () {
    testWidgets('displays the inventory screen title', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Inventory'), findsOneWidget);
      expect(find.text('Add item'), findsOneWidget);
    });

    testWidgets('displays empty inventory message', (tester) async {
      await pumpScreen(tester);

      expect(
        find.text('No supplies yet. Tap "Add item".'),
        findsOneWidget,
      );
    });

    testWidgets('displays inventory item details', (tester) async {
      provider.addInventoryItem(makeItem());

      await pumpScreen(tester);

      expect(find.text('Gel Base Coat'), findsOneWidget);
      expect(find.text('polish'), findsOneWidget);
      expect(find.text('Min 3'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
    });

    testWidgets('displays low stock warning when items are low',
        (tester) async {
      provider.addInventoryItem(
        makeItem(quantity: 2, minThreshold: 3),
      );

      await pumpScreen(tester);

      expect(find.text('1 item is low in stock'), findsOneWidget);
      expect(find.text('Low stock'), findsOneWidget);
    });

    testWidgets('displays plural low stock warning for multiple items',
        (tester) async {
      provider.addInventoryItem(
        makeItem(id: '1', quantity: 1, minThreshold: 3),
      );
      provider.addInventoryItem(
        makeItem(id: '2', name: 'Nail Tips', quantity: 2, minThreshold: 5),
      );

      await pumpScreen(tester);

      expect(find.text('2 items are low in stock'), findsOneWidget);
    });

    testWidgets('does not display low stock warning when stock is sufficient',
        (tester) async {
      provider.addInventoryItem(
        makeItem(quantity: 10, minThreshold: 3),
      );

      await pumpScreen(tester);

      expect(find.textContaining('low in stock'), findsNothing);
      expect(find.text('Low stock'), findsNothing);
    });
  });

  group('Inventory quantity controls', () {
    testWidgets('increments item quantity', (tester) async {
      provider.addInventoryItem(makeItem(quantity: 10));

      await pumpScreen(tester);

      await tester.tap(find.byTooltip('Add one'));
      await tester.pumpAndSettle();

      expect(provider.inventory.first.itemQuantity, 11);
      expect(find.text('11'), findsOneWidget);
    });

    testWidgets('decrements item quantity', (tester) async {
      provider.addInventoryItem(makeItem(quantity: 10));

      await pumpScreen(tester);

      await tester.tap(find.byTooltip('Remove one'));
      await tester.pumpAndSettle();

      expect(provider.inventory.first.itemQuantity, 9);
      expect(find.text('9'), findsOneWidget);
    });

    testWidgets('disables decrement button when quantity is zero',
        (tester) async {
      provider.addInventoryItem(makeItem(quantity: 0));

      await pumpScreen(tester);

      final buttonFinder = find.ancestor(
        of: find.byTooltip('Remove one'),
        matching: find.byType(IconButton),
      );

      final button = tester.widget<IconButton>(buttonFinder);

      expect(button.onPressed, isNull);
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('updates low stock warning after quantity changes',
        (tester) async {
      provider.addInventoryItem(
        makeItem(quantity: 4, minThreshold: 3),
      );

      await pumpScreen(tester);

      expect(find.text('Low stock'), findsNothing);

      await tester.tap(find.byTooltip('Remove one'));
      await tester.pumpAndSettle();

      expect(find.text('Low stock'), findsOneWidget);
      expect(find.text('1 item is low in stock'), findsOneWidget);
    });
  });

  group('Add inventory form', () {
    testWidgets('opens the add supply bottom sheet', (tester) async {
      await pumpScreen(tester);
      await openAddSheet(tester);

      expect(find.text('Add supply'), findsOneWidget);
      expect(find.text('Item name'), findsOneWidget);
      expect(find.text('Quantity'), findsOneWidget);
      expect(find.text('Low stock at'), findsOneWidget);
      expect(find.text('Unit price (RM)'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('shows validation errors for empty required fields',
        (tester) async {
      await pumpScreen(tester);
      await openAddSheet(tester);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Enter the item name'), findsOneWidget);
      expect(find.text('Enter a whole number'), findsNWidgets(2));
      expect(find.text('Enter a price'), findsOneWidget);
    });

    testWidgets('rejects negative quantities and thresholds',
        (tester) async {
      await pumpScreen(tester);
      await openAddSheet(tester);

      await enterField(tester, 'Item name', 'Nail Tips');
      await enterField(tester, 'Quantity', '-1');
      await enterField(tester, 'Low stock at', '-2');
      await enterField(tester, 'Unit price (RM)', '5.00');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Cannot be below 0'), findsNWidgets(2));
      expect(provider.inventory, isEmpty);
    });

    testWidgets('rejects decimal quantity values', (tester) async {
      await pumpScreen(tester);
      await openAddSheet(tester);

      await enterField(tester, 'Item name', 'Nail Tips');
      await enterField(tester, 'Quantity', '2.5');
      await enterField(tester, 'Low stock at', '3');
      await enterField(tester, 'Unit price (RM)', '5.00');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a whole number'), findsOneWidget);
      expect(provider.inventory, isEmpty);
    });

    testWidgets('allows selecting an inventory category', (tester) async {
      await pumpScreen(tester);
      await openAddSheet(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'tools'));
      await tester.pumpAndSettle();

      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'tools'),
      );

      expect(chip.selected, isTrue);
    });

    testWidgets('successfully adds a new inventory item',
        (tester) async {
      await pumpScreen(tester);
      await openAddSheet(tester);

      await enterField(tester, 'Item name', 'Nail Tips');
      await enterField(tester, 'Quantity', '20');
      await enterField(tester, 'Low stock at', '5');
      await enterField(tester, 'Unit price (RM)', '12.50');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(provider.inventory.length, 1);
      expect(provider.inventory.first.itemName, 'Nail Tips');
      expect(provider.inventory.first.itemQuantity, 20);
      expect(provider.inventory.first.itemMinThreshold, 5);
      expect(provider.inventory.first.itemUnitPrice, 12.50);

      expect(find.text('Nail Tips'), findsOneWidget);
      expect(find.text('Nail Tips added to stock.'), findsOneWidget);
    });

    testWidgets('trims whitespace from the new item name',
        (tester) async {
      await pumpScreen(tester);
      await openAddSheet(tester);

      await enterField(tester, 'Item name', '  Nail Tips  ');
      await enterField(tester, 'Quantity', '10');
      await enterField(tester, 'Low stock at', '2');
      await enterField(tester, 'Unit price (RM)', '8.00');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(provider.inventory.first.itemName, 'Nail Tips');
    });
  });
}

