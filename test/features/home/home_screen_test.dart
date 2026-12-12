import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/database/vault_repository.dart';
import 'package:kipsy/features/home/presentation/home_screen.dart';

void main() {
  late AppDatabase database;
  late VaultRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = VaultRepository(database);
  });

  tearDown(() => database.close());

  testWidgets('floating bottom navigation switches between app sections', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(vaultRepository: repository)),
    );

    expect(find.text('Your space is ready'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('navigation-tab-collections')));
    await tester.pumpAndSettle();

    expect(find.text('Your collections'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('navigation-tab-screenshots')));
    await tester.pumpAndSettle();

    expect(find.text('Screenshots you save will appear here.'), findsOneWidget);
  });

  testWidgets('plus button saves a note to the local vault', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(vaultRepository: repository)),
    );

    await tester.tap(find.byKey(const ValueKey('add-saved-data')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Save to Kipsy'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'A useful thought\nwith a second line',
    );
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final savedItems = await database.select(database.items).get();
    expect(savedItems, hasLength(1));
    expect(savedItems.single.title, 'A useful thought');
    expect(savedItems.single.content, 'A useful thought\nwith a second line');
    expect(savedItems.single.type, 'text');
  });
}
