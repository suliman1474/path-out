import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/main.dart';
import 'package:path_out/screens/update_required_screen.dart';
import 'package:path_out/ui/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home screen shows Path Out', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PathOutApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('PATH'), findsOneWidget);
    expect(find.text('OUT'), findsOneWidget);
    expect(find.text('START VOYAGE'), findsOneWidget);
    expect(find.text('DAILY TIDE'), findsOneWidget);
    expect(find.text('Chart your course.'), findsOneWidget);
  });

  testWidgets('start voyage opens the first chapter map', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PathOutApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('START VOYAGE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('FIRST PATHS'), findsOneWidget);
    expect(find.text('CHAPTER 1'), findsOneWidget);
    expect(find.text('PREV'), findsOneWidget);
    expect(find.text('NEXT'), findsOneWidget);
    expect(find.text('CHAPTERS'), findsOneWidget);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('continue opens the chapter of the latest unlocked level', (tester) async {
    SharedPreferences.setMockInitialValues({
      'path_out_unlocked': 10,
    });
    await tester.pumpWidget(const PathOutApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('CONTINUE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('CROSSINGS'), findsOneWidget);
    expect(find.text('CHAPTER 2'), findsOneWidget);
    expect(find.text('FIRST PATHS'), findsNothing);
    expect(find.text('11'), findsOneWidget);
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
    expect(find.text('PATH'), findsOneWidget);
    expect(find.text('START VOYAGE'), findsOneWidget);
    expect(find.text('DAILY TIDE'), findsOneWidget);
  });

  testWidgets('update required screen blocks play until update', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const UpdateRequiredScreen(),
      ),
    );
    await tester.pump();
    expect(find.text('PATH OUT'), findsOneWidget);
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('UPDATE'), findsOneWidget);
    expect(find.text('START VOYAGE'), findsNothing);
  });
}
