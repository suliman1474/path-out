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
    expect(level.hasTides, isFalse);
  });

  test('tide traps start at level 50 and stay solvable', () {
    expect(LevelCatalog.byIndex(48).hasTides, isFalse);
    expect(LevelCatalog.byIndex(49).hasTides, isTrue);
    for (var i = 49; i < LevelCatalog.count; i++) {
      final level = LevelCatalog.byIndex(i);
      expect(level.hasTides, isTrue, reason: 'Level ${i + 1} has no tide arrow');
      expect(BoardState(level).isSolvable, isTrue, reason: 'Level ${i + 1} is not solvable');
    }
  });

  test('a tide sandbar can stick a board, and one reverse is available', () {
    final stuck = _firstStuckBoard(LevelCatalog.byIndex(49));
    expect(stuck, isNotNull, reason: 'Level 50 never reaches a stuck board');
    expect(stuck!.stuck, isTrue);
    expect(stuck.turnsLeft, 1);
    final target = stuck.liveArrows.first;
    expect(stuck.reverse(target.id), isTrue);
    expect(stuck.turnsLeft, 0);
    expect(stuck.arrowById(target.id).turned, isTrue);
    if (!stuck.stuck) {
      expect(stuck.canOfferAdTurn, isFalse);
      expect(stuck.grantAdTurn(), isFalse);
      return;
    }
    expect(stuck.canOfferAdTurn, isTrue);
    expect(stuck.grantAdTurn(), isTrue);
    expect(stuck.adTurnUsed, isTrue);
    expect(stuck.turnsLeft, 1);
    expect(stuck.reverse(target.id), isTrue);
    expect(stuck.turnsLeft, 0);
    expect(stuck.grantAdTurn(), isFalse);
  });
}

BoardState? _firstStuckBoard(Level level) {
  final seen = <String>{};
  final queue = <BoardState>[BoardState(level)];
  while (queue.isNotEmpty) {
    final board = queue.removeLast();
    if (!seen.add(board.fingerprint)) continue;
    if (board.stuck) return board;
    for (final arrow in board.liveArrows) {
      if (!board.canExit(arrow)) continue;
      queue.add(board.clone()..release(arrow.id));
    }
  }
  return null;
}
