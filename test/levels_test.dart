import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/levels.dart';
import 'package:path_out/game/models.dart';

void main() {
  test('every catalog level is solvable and starts with a free arrow', () {
    for (final level in LevelCatalog.all) {
      final board = BoardState(level);
      expect(level.arrows.length, greaterThanOrEqualTo(8), reason: 'Level ${level.index + 1} is too sparse');
      expect(board.firstFreeArrow(), isNotNull, reason: 'Level ${level.index + 1} has no opening move');
      expect(board.isSolvable, isTrue, reason: 'Level ${level.index + 1} is not solvable');
      for (final arrow in level.arrows) {
        expect(arrow.cells.every(level.isPlayable), isTrue, reason: 'Level ${level.index + 1} leaves the shape');
      }
    }
  });

  test('levels 7 to 30 ask for move order', () {
    for (var i = 6; i < 30; i++) {
      final level = LevelCatalog.byIndex(i);
      final board = BoardState(level);
      final free = board.liveArrows.where(board.canExit).length;
      expect(level.arrows.length, greaterThanOrEqualTo(10), reason: 'Level ${i + 1} is too small');
      expect(free, lessThanOrEqualTo(3), reason: 'Level ${i + 1} still has $free free arrows');
      expect(free, lessThan(level.arrows.length), reason: 'Level ${i + 1} is fully open');
    }
  });

  test('levels from 30 use shaped boards', () {
    expect(LevelCatalog.byIndex(28).isShaped, isFalse);
    expect(LevelCatalog.byIndex(29).isShaped, isTrue);
    expect(LevelCatalog.count, 200);
    expect(LevelCatalog.chapterCount, 20);
  });

  test('daily board is solvable', () {
    final level = LevelCatalog.daily(DateTime(2026, 12, 22));
    final board = BoardState(level);
    expect(board.firstFreeArrow(), isNotNull);
    expect(board.isSolvable, isTrue);
  });
}
