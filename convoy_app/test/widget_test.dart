import 'package:convoy_app/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Demo login opens the home screen', (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: ConvoyaApp()));
    await tester.pumpAndSettle();

    expect(find.text('Plan the drive together'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'june@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('June'), findsOneWidget);
    expect(find.text('Weekend Drive'), findsOneWidget);

    await tester.ensureVisible(find.text('Create convoy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create convoy'));
    await tester.pumpAndSettle();

    expect(find.text('Start a group'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Campus Run');
    await tester.enterText(find.byType(TextFormField).at(1), 'KLCC');
    await tester.tap(find.widgetWithText(FilledButton, 'Create convoy'));
    await tester.pumpAndSettle();

    expect(find.text('Convoy created'), findsOneWidget);

    await tester.tap(find.text('Convoys'));
    await tester.pumpAndSettle();
    expect(find.text('Campus Run'), findsOneWidget);

    await tester.tap(find.text('Campus Run'));
    await tester.pumpAndSettle();
    expect(find.text('Open live map'), findsOneWidget);

    await tester.tap(find.text('Open live map'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sample data'), findsOneWidget);
  });
}
