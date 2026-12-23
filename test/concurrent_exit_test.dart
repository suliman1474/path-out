import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/levels.dart';
import 'package:path_out/game/models.dart';
import 'package:path_out/screens/game_screen.dart';
import 'package:path_out/widgets/puzzle_board.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a second free arrow can leave while the first is still sliding', (tester) async {
    SharedPreferences.setMockInitialValues({
      'path_out_seen_help': true,
    });
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: GameScreen(levelIndex: 0)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    if (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pump();
    }
    expect(find.textContaining('8 left'), findsOneWidget);

    final level = LevelCatalog.byIndex(0);
    final board = BoardState(level);
    final free = board.liveArrows.where(board.canExit).toList();
    expect(free.length, greaterThanOrEqualTo(2));

    await tester.tapAt(_cellCenter(tester, level, free[0].head));
    await tester.tapAt(_cellCenter(tester, level, free[1].head));
    await tester.pump();

    expect(find.textContaining('6 left'), findsOneWidget);
    expect(find.text('Level clear'), findsNothing);

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('6 left'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('6 left'), findsOneWidget);
    expect(find.text('Level clear'), findsNothing);
  });
}

Offset _cellCenter(WidgetTester tester, Level level, Cell cell) {
  final box = tester.getRect(find.byType(PuzzleBoard));
  final cellSize = min(
    box.width / (level.cols + 1.6),
    box.height / (level.rows + 1.6),
  );
  final pad = cellSize * 1.15;
  final paintWidth = cellSize * level.cols + pad * 2;
  final paintHeight = cellSize * level.rows + pad * 2;
  final origin = Offset(
    box.left + (box.width - paintWidth) / 2,
    box.top + (box.height - paintHeight) / 2,
  );
  return origin + Offset(pad + (cell.x + 0.5) * cellSize, pad + (cell.y + 0.5) * cellSize);
}
