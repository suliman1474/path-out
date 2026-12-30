import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/playtest.dart';
import 'package:path_out/screens/chapter_map_screen.dart';
import 'package:path_out/screens/game_screen.dart';
import 'package:path_out/screens/home_screen.dart';
import 'package:path_out/ui/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _shotKey = Key('play-store-shot');
const _phonePhysical = Size(1080, 1920);
const _phoneDpr = 2.5;
const _featurePhysical = Size(1024, 500);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Playtest.unlockAllOverride = false;
    await _loadFont('Nunito', 'assets/fonts/Nunito-Variable.ttf');
    await _loadFont('Fredoka', 'assets/fonts/Fredoka-Variable.ttf');
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final symbolBytes = await File(r'C:\Windows\Fonts\seguisym.ttf').readAsBytes();
    final symbols = FontLoader('Segoe UI Symbol')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(symbolBytes)));
    await symbols.load();
  });

  tearDownAll(() {
    Playtest.unlockAllOverride = null;
  });

  testWidgets('write Play Store phone screenshots', (tester) async {
    tester.view.physicalSize = _phonePhysical;
    tester.view.devicePixelRatio = _phoneDpr;
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    Directory('assets/play_store').createSync(recursive: true);

    await _prefs({
      'path_out_seen_help': true,
      'path_out_seen_tide_demo': true,
      'path_out_hints_left': 2,
      'path_out_hint_day': '2026-12-27',
    });
    await _pump(tester, const HomeScreen(key: ValueKey('home')));
    await _save(tester, '03-phone-home-1080x1920.png', _phoneDpr);

    await _prefs({
      'path_out_seen_help': true,
      'path_out_seen_tide_demo': true,
      'path_out_unlocked': 4,
      'path_out_stars': '3,3,3,3',
    });
    await _pump(tester, const ChapterMapScreen(key: ValueKey('map'), initialChapter: 0));
    await _save(tester, '04-phone-map-1080x1920.png', _phoneDpr);

    await _prefs({
      'path_out_seen_help': true,
      'path_out_seen_tide_demo': true,
      'path_out_hints_left': 2,
      'path_out_hint_day': '2026-12-27',
    });
    await _pump(tester, const GameScreen(key: ValueKey('level-1'), levelIndex: 0));
    await _save(tester, '05-phone-level-1080x1920.png', _phoneDpr);

    await _prefs({
      'path_out_seen_help': true,
      'path_out_seen_tide_demo': true,
      'path_out_hints_left': 2,
      'path_out_hint_day': '2026-12-27',
    });
    await _pump(tester, const GameScreen(key: ValueKey('daily'), levelIndex: 0, daily: true));
    await _save(tester, '06-phone-daily-1080x1920.png', _phoneDpr);

    await _prefs({
      'path_out_seen_help': true,
      'path_out_seen_tide_demo': true,
      'path_out_unlocked': 29,
      'path_out_hints_left': 2,
      'path_out_hint_day': '2026-12-27',
    });
    await _pump(tester, const GameScreen(key: ValueKey('level-30'), levelIndex: 29));
    await _save(tester, '07-phone-shaped-1080x1920.png', _phoneDpr);

    await _prefs({
      'path_out_seen_help': true,
      'path_out_seen_tide_demo': true,
      'path_out_unlocked': 49,
      'path_out_hints_left': 2,
      'path_out_hint_day': '2026-12-27',
    });
    await _pump(tester, const GameScreen(key: ValueKey('level-50'), levelIndex: 49));
    await _save(tester, '08-phone-tide-1080x1920.png', _phoneDpr);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('write Play Store feature graphic', (tester) async {
    tester.view.physicalSize = _featurePhysical;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const RepaintBoundary(
          key: _shotKey,
          child: Scaffold(
            backgroundColor: AppColors.navy,
            body: _FeatureGraphic(),
          ),
        ),
      ),
    );
    await _settleAssets(tester);
    await _save(tester, '02-feature-graphic-1024x500.png', 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _FeatureGraphic extends StatelessWidget {
  const _FeatureGraphic();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 1024,
      height: 500,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/ocean_boat_bg.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0.18, 0.42),
            filterQuality: FilterQuality.high,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xD9F3E6C8),
                  Color(0x99F3E6C8),
                  Color(0x33F3E6C8),
                  Color(0x00000000),
                ],
                stops: [0, 0.38, 0.62, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(72, 0, 460, 0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PATH OUT',
                  style: gameTitle(size: 72, color: AppColors.navy).copyWith(
                    height: 0.9,
                    shadows: const [
                      Shadow(color: Color(0xB3F3E6C8), offset: Offset(0, 1)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Chart your course.',
                  style: chartCaption(size: 28, color: AppColors.navy),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _prefs(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  for (final entry in values.entries) {
    final value = entry.value;
    if (value is bool) {
      await prefs.setBool(entry.key, value);
    } else if (value is int) {
      await prefs.setInt(entry.key, value);
    } else if (value is String) {
      await prefs.setString(entry.key, value);
    }
  }
}

Future<void> _loadFont(String family, String asset) async {
  final loader = FontLoader(family)..addFont(rootBundle.load(asset));
  await loader.load();
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme().copyWith(
        textTheme: buildTheme().textTheme.apply(
          fontFamilyFallback: const ['Segoe UI Symbol'],
        ),
      ),
      builder: (context, child) {
        return DefaultTextStyle.merge(
          style: const TextStyle(fontFamilyFallback: ['Segoe UI Symbol']),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: RepaintBoundary(
        key: _shotKey,
        child: home,
      ),
    ),
  );
  await _settleAssets(tester);
}

Future<void> _settleAssets(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

Future<void> _save(WidgetTester tester, String name, double pixelRatio) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('assets/play_store/$name');
    await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
    image.dispose();
  });
}
