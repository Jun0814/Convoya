import 'package:convoy_app/app/app.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Demo login opens clubs, the map, and the garage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: ConvoyaApp()));
    await tester.pumpAndSettle();

    expect(find.text('Plan the drive together'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'june@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'LOG IN'));
    await tester.pumpAndSettle();

    expect(find.text('June'), findsOneWidget);
    expect(find.text('Sunset Espresso'), findsOneWidget);

    await tester.tap(find.text('Clubs'));
    await tester.pumpAndSettle();
    expect(find.text('No clubs yet'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'CREATE A CLUB'));
    await tester.pumpAndSettle();

    expect(find.text('Name your club'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'campusrun');
    await tester.enterText(find.byType(TextFormField).at(1), 'Campus Run');
    await tester.tap(find.widgetWithText(FilledButton, 'CONTINUE'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'SKIP'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'CREATE CLUB'));
    await tester.pumpAndSettle();

    expect(find.text('Club created'), findsOneWidget);
    expect(find.text('Campus Run'), findsOneWidget);

    await tester.tap(find.text('Maps'));
    await tester.pumpAndSettle();
    expect(find.text('Sunset Espresso'), findsWidgets);

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Create an event'), findsOneWidget);
    expect(find.text('Car Meet'), findsWidgets);
    expect(find.text('Drive'), findsWidgets);
    expect(find.text('Track Day'), findsNothing);

    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My cars'));
    await tester.pumpAndSettle();
    expect(find.text('Honda Accord'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.text('Aina Rahman'), findsOneWidget);
  });
}
