import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mockito/mockito.dart';
import 'package:blood_donation_app/providers/blood_request_provider.dart';
import 'package:blood_donation_app/screens/home/doctor/update_inventory.dart';

class MockBloodRequestProvider extends Mock implements BloodRequestProvider {}

void main() {
  late MockBloodRequestProvider mockProvider;

  setUp(() {
    mockProvider = MockBloodRequestProvider();
  });

  testWidgets('Update Inventory screen displays correctly', (WidgetTester tester) async {
    // Arrange
    when(mockProvider.getBloodAvailability()).thenAnswer(
      (_) => Stream.value({'A+': 5, 'B+': 3}),
    );
    when(mockProvider.getInventoryHistory()).thenAnswer(
      (_) => Stream.value([]),
    );

    // Act
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<BloodRequestProvider>.value(
          value: mockProvider,
          child: const UpdateInventory(),
        ),
      ),
    );

    // Assert
    expect(find.text('Update Blood Inventory'), findsOneWidget);
    expect(find.text('Current Inventory'), findsOneWidget);
    expect(find.text('Update Inventory'), findsOneWidget);
    expect(find.text('Inventory History'), findsOneWidget);
  });

  testWidgets('Update Inventory form validation works', (WidgetTester tester) async {
    // Arrange
    when(mockProvider.getBloodAvailability()).thenAnswer(
      (_) => Stream.value({'A+': 5, 'B+': 3}),
    );
    when(mockProvider.getInventoryHistory()).thenAnswer(
      (_) => Stream.value([]),
    );

    // Act
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<BloodRequestProvider>.value(
          value: mockProvider,
          child: const UpdateInventory(),
        ),
      ),
    );

    // Enter invalid value
    await tester.enterText(find.byType(TextFormField).first, '-1');
    await tester.tap(find.text('Update Inventory'));
    await tester.pump();

    // Assert
    expect(find.text('Please enter a valid number'), findsOneWidget);
  });

  testWidgets('Update Inventory shows success message', (WidgetTester tester) async {
    // Arrange
    when(mockProvider.getBloodAvailability()).thenAnswer(
      (_) => Stream.value({'A+': 5, 'B+': 3}),
    );
    when(mockProvider.getInventoryHistory()).thenAnswer(
      (_) => Stream.value([]),
    );
    when(mockProvider.updateBloodInventory(any)).thenAnswer((_) async {});

    // Act
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<BloodRequestProvider>.value(
          value: mockProvider,
          child: const UpdateInventory(),
        ),
      ),
    );

    // Enter valid value
    await tester.enterText(find.byType(TextFormField).first, '5');
    await tester.tap(find.text('Update Inventory'));
    await tester.pump();

    // Assert
    expect(find.text('Inventory updated successfully'), findsOneWidget);
  });

  testWidgets('Update Inventory shows error message', (WidgetTester tester) async {
    // Arrange
    when(mockProvider.getBloodAvailability()).thenAnswer(
      (_) => Stream.value({'A+': 5, 'B+': 3}),
    );
    when(mockProvider.getInventoryHistory()).thenAnswer(
      (_) => Stream.value([]),
    );
    when(mockProvider.updateBloodInventory(any)).thenThrow(Exception('Test error'));

    // Act
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<BloodRequestProvider>.value(
          value: mockProvider,
          child: const UpdateInventory(),
        ),
      ),
    );

    // Enter valid value
    await tester.enterText(find.byType(TextFormField).first, '5');
    await tester.tap(find.text('Update Inventory'));
    await tester.pump();

    // Assert
    expect(find.text('Exception: Test error'), findsOneWidget);
  });
} 