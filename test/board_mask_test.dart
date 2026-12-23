import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/board_mask.dart';
import 'package:path_out/game/levels.dart';
import 'package:path_out/game/models.dart';

void main() {
  test('picture boards start at level 71 and keep the earlier shapes', () {
    expect(LevelCatalog.byIndex(28).isShaped, isFalse);
    expect(LevelCatalog.byIndex(29).isShaped, isTrue);
    expect(_same(LevelCatalog.byIndex(69).mask, BoardMask.forLevel(index: 69, cols: 9, rows: 10)), isTrue);
    expect(_same(LevelCatalog.byIndex(70).mask, BoardMask.heart(9, 10)), isTrue);
    expect(_same(LevelCatalog.byIndex(100).mask, BoardMask.fish(9, 10)), isTrue);
    expect(_same(LevelCatalog.byIndex(130).mask, BoardMask.bird(9, 10)), isTrue);
    expect(_same(LevelCatalog.byIndex(160).mask, BoardMask.cat(9, 10)), isTrue);
  });

  test('picture masks stay large enough to play', () {
    expect(BoardMask.heart(9, 10).length, greaterThanOrEqualTo(18));
    expect(BoardMask.fish(9, 10).length, greaterThanOrEqualTo(18));
    expect(BoardMask.bird(9, 10).length, greaterThanOrEqualTo(18));
    expect(BoardMask.cat(9, 10).length, greaterThanOrEqualTo(18));
  });
}

bool _same(Set<Cell> a, Set<Cell> b) => a.length == b.length && a.containsAll(b);
