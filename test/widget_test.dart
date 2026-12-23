import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home screen shows Path Out', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PathOutApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Path Out'), findsOneWidget);
    expect(find.text('Start level 1'), findsOneWidget);
    expect(find.text('Play daily board'), findsOneWidget);
    expect(find.text('Daily board'), findsOneWidget);
    expect(find.text('A new board every day'), findsOneWidget);
    expect(find.text('0 / 200'), findsOneWidget);
    expect(find.text('First Paths'), findsOneWidget);
  });

  testWidgets('home screen stays intact on a narrow phone', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const PathOutApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.takeException(), isNull);
    expect(find.text('Path Out'), findsOneWidget);
    expect(find.text('Start level 1'), findsOneWidget);
    expect(find.text('Play daily board'), findsOneWidget);
  });
}
