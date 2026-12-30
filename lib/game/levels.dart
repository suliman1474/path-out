import 'dart:math';

import 'board_mask.dart';
import 'models.dart';

class LevelCatalog {
  static const int count = 200;
  static final Map<int, Level> _cache = {};
  static final Map<String, Level> _dailyCache = {};

  static const chapterNames = [
    'First Paths',
    'Crossings',
    'Tight Turns',
    'Crowded Yard',
    'Knots',
    'Rush',
    'Maze',
    'Last Gate',
    'Switchbacks',
    'Narrows',
    'Islands',
    'Crown',
    'Labyrinth',
    'Fault Line',
    'High Wall',
    'Crosswind',
    'Deep Cut',
    'Iron Ring',
    'Night Path',
    'Final Gate',
  ];

  static int get chapterCount => (count / 10).ceil();

  static List<Level> get all => [
        for (var i = 0; i < count; i++) byIndex(i),
      ];

  static String chapterName(int index) {
    final chapter = index.clamp(0, count - 1) ~/ 10;
    if (chapter < chapterNames.length) return chapterNames[chapter];
    return 'Chapter ${chapter + 1}';
  }

  static Level byIndex(int index) {
    final safe = index.clamp(0, count - 1);
    return _cache.putIfAbsent(safe, () {
      var level = addTides(build(safe), daily: false);
      if (safe >= 49 && !level.hasTides) {
        for (var attempt = 0; attempt < 24; attempt++) {
          final rebuilt = _tryBuild(
            index: safe,
            seed: 61000 + safe * 17 + attempt * 23,
          );
          if (rebuilt == null) continue;
          level = addTides(rebuilt, daily: false);
          if (level.hasTides) break;
        }
      }
      return level;
    });
  }

  static Level daily(DateTime now) {
    final local = now.toLocal();
    final key =
        '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    return _dailyCache.putIfAbsent(key, () {
      final seed = local.year * 10000 + local.month * 100 + local.day;
      for (var attempt = 0; attempt < 48; attempt++) {
        final level = _tryBuild(
          index: 42,
          seed: seed * 17 + attempt * 29,
          daily: true,
        );
        if (level != null) return level;
      }
      return byIndex(29);
    });
  }

  static Level build(int index) {
    Level? best;
    var bestFree = 99;
    for (var attempt = 0; attempt < 72; attempt++) {
      final level = _tryBuild(index: index, seed: 9000 + index * 31 + attempt * 17);
      if (level == null) continue;
      final board = BoardState(level);
      final free = board.liveArrows.where(board.canExit).length;
      if (free < bestFree) {
        best = level;
        bestFree = free;
      }
      if (free <= _maxFree(index)) return level;
    }
    if (best != null) return best;
    for (var attempt = 0; attempt < 24; attempt++) {
      final level = _tryBuild(
        index: index,
        seed: 44000 + index * 13 + attempt * 19,
        relaxed: true,
      );
      if (level != null) return level;
    }
    return _fallback(index);
  }

  static int _maxFree(int index) {
    if (index < 6) return 4;
    if (index < 12) return 2;
    return 1;
  }

  static Level? _tryBuild({
    required int index,
    required int seed,
    bool daily = false,
    bool relaxed = false,
  }) {
    final rng = Random(seed);
    final cols = daily
        ? 8
        : index < 6
            ? 6
            : index < 18
                ? 7
                : index < 40
                    ? 8
                    : 9;
    final rows = daily ? 9 : (index < 10 ? cols : cols + 1);
    final mask = BoardMask.forLevel(index: index, cols: cols, rows: rows, daily: daily);
    final target = daily
        ? 20
        : index < 6
            ? 10
            : index < 12
                ? 14
                : index < 30
                    ? 18
                    : index < 80
                        ? 20
                        : 22;
    final occupied = <Cell>{};
    final arrows = <ArrowPiece>[];
    final allowBend = daily || index >= 1;

    final maxFree = _maxFree(daily ? 29 : index);
    final shaped = mask.length < cols * rows;
    final minFill = relaxed
        ? 8
        : index < 6 && !daily
            ? 8
            : shaped
                ? max(8, min(12, mask.length ~/ 4))
                : max(10, min(target - 4, mask.length ~/ 3));
    for (var id = 0; id < target + 10; id++) {
      var piece = _placeArrow(
        id: id,
        cols: cols,
        rows: rows,
        mask: mask,
        occupied: occupied,
        existing: arrows,
        rng: rng,
        allowBend: allowBend,
        mustBlock: arrows.length >= minFill,
      );
      if (piece == null && arrows.length < minFill) {
        piece = _placeArrow(
          id: id,
          cols: cols,
          rows: rows,
          mask: mask,
          occupied: occupied,
          existing: arrows,
          rng: rng,
          allowBend: allowBend,
          allowEdgeExit: true,
        );
      }
      if (piece == null && relaxed) {
        piece = _placeArrow(
          id: id,
          cols: cols,
          rows: rows,
          mask: mask,
          occupied: occupied,
          existing: arrows,
          rng: rng,
          allowBend: allowBend,
          allowEdgeExit: true,
        );
      }
      if (piece == null) break;
      arrows.add(piece);
      occupied.addAll(piece.cells);
      if (arrows.length >= minFill && _freeCount(arrows, cols, rows, mask) <= maxFree) {
        break;
      }
    }

    var nextId = arrows.length;
    while (arrows.length >= minFill &&
        _freeCount(arrows, cols, rows, mask) > maxFree &&
        nextId < target + 12) {
      final blocker = _placeBlocker(
        id: nextId,
        cols: cols,
        rows: rows,
        mask: mask,
        occupied: occupied,
        existing: arrows,
        rng: rng,
        allowBend: allowBend,
      );
      if (blocker == null) break;
      arrows.add(blocker);
      occupied.addAll(blocker.cells);
      nextId += 1;
    }

    if (arrows.length < minFill) return null;

    final level = Level(
      index: daily ? -1 : index,
      cols: cols,
      rows: rows,
      arrows: arrows,
      mask: mask,
      difficulty: daily
          ? 'Daily'
          : index < 6
              ? 'Easy'
              : index < 29
                  ? 'Normal'
                  : index < 80
                      ? 'Hard'
                      : 'Expert',
    );
    final board = BoardState(level);
    if (!board.isSolvable) return null;
    return level;
  }

  static Level addTides(Level level, {required bool daily}) {
    if (daily || level.index < 49) return level;
    final rng = Random(17000 + level.index * 19);
    final want = level.index >= 79 ? 2 : 1;
    final occupied = {
      for (final arrow in level.arrows) ...arrow.cells,
    };
    final empty = [
      for (final cell in level.mask)
        if (!occupied.contains(cell)) cell,
    ];
    final options = <ArrowPiece>[];
    for (final tide in level.arrows) {
      for (final cell in empty) {
        if (_blocksAnotherRay(level, tide.id, cell)) {
          options.add(tide.copyWith(tide: true, sandbar: cell));
        }
      }
    }
    if (options.isEmpty) {
      for (final tide in level.arrows) {
        for (final cell in empty) {
          options.add(tide.copyWith(tide: true, sandbar: cell));
        }
      }
    }
    options.shuffle(rng);

    final sticky = <ArrowPiece>[];
    final safe = <ArrowPiece>[];
    for (final option in options) {
      final trial = _replaceArrows(level, {option.id: option});
      final board = BoardState(trial);
      if (!board.isSolvable) continue;
      if (_canReachStuck(board)) {
        sticky.add(option);
      } else {
        safe.add(option);
      }
      if (sticky.length >= want * 4) break;
    }

    final chosen = <int, ArrowPiece>{};
    final usedBars = <Cell>{};
    for (final candidate in [...sticky, ...safe]) {
      if (chosen.length >= want) break;
      final bar = candidate.sandbar;
      if (bar == null || chosen.containsKey(candidate.id) || usedBars.contains(bar)) {
        continue;
      }
      chosen[candidate.id] = candidate;
      usedBars.add(bar);
      if (!BoardState(_replaceArrows(level, chosen)).isSolvable) {
        chosen.remove(candidate.id);
        usedBars.remove(bar);
      }
    }
    if (chosen.isEmpty) return level;
    return _replaceArrows(level, chosen);
  }

  static bool _blocksAnotherRay(Level level, int tideId, Cell cell) {
    return level.arrows.any((other) {
      if (other.id == tideId) return false;
      var cursor = other.head.step(other.dir);
      while (level.inBounds(cursor)) {
        if (cursor == cell) return true;
        cursor = cursor.step(other.dir);
      }
      return false;
    });
  }

  static bool _canReachStuck(BoardState start) {
    final seen = <String>{};
    final queue = <BoardState>[start.clone()];
    while (queue.isNotEmpty) {
      final board = queue.removeLast();
      if (!seen.add(board.fingerprint)) continue;
      if (board.stuck) return true;
      for (final arrow in board.liveArrows) {
        if (!board.canExit(arrow)) continue;
        queue.add(board.clone()..release(arrow.id));
      }
    }
    return false;
  }

  static Level _replaceArrows(Level level, Map<int, ArrowPiece> chosen) {
    return Level(
      index: level.index,
      cols: level.cols,
      rows: level.rows,
      mask: level.mask,
      difficulty: level.difficulty,
      arrows: [
        for (final arrow in level.arrows) chosen[arrow.id] ?? arrow,
      ],
    );
  }

  static int _freeCount(List<ArrowPiece> arrows, int cols, int rows, Set<Cell> mask) {
    final level = Level(
      index: 0,
      cols: cols,
      rows: rows,
      arrows: arrows,
      mask: mask,
      difficulty: 'Easy',
    );
    final board = BoardState(level);
    return board.liveArrows.where(board.canExit).length;
  }

  static ArrowPiece? _placeArrow({
    required int id,
    required int cols,
    required int rows,
    required Set<Cell> mask,
    required Set<Cell> occupied,
    required List<ArrowPiece> existing,
    required Random rng,
    required bool allowBend,
    bool mustBlock = false,
    bool allowEdgeExit = false,
  }) {
    final dirs = [...Dir.values]..shuffle(rng);
    final heads = mask.toList()..shuffle(rng);
    final candidates = <ArrowPiece>[];

    for (final dir in dirs) {
      for (final head in heads) {
        if (occupied.contains(head)) continue;
        if (!_pathClear(head, dir, cols, rows, mask, occupied)) continue;
        if (!allowEdgeExit && existing.isNotEmpty && !mask.contains(head.step(dir))) {
          continue;
        }
        final length = 2 + rng.nextInt(allowBend ? 4 : 3);
        final cells = _grow(
          head: head,
          dir: dir,
          length: length,
          mask: mask,
          occupied: occupied,
          rng: rng,
          allowBend: allowBend,
        );
        if (cells == null) continue;
        candidates.add(ArrowPiece(id: id, cells: cells, dir: dir));
        if (candidates.length >= 20) break;
      }
      if (candidates.length >= 20) break;
    }
    if (candidates.isEmpty) return null;
    if (existing.isEmpty) return candidates.first;

    candidates.sort((a, b) {
      final score = _blockScore(b, existing, occupied, cols, rows, mask)
          .compareTo(_blockScore(a, existing, occupied, cols, rows, mask));
      if (score != 0) return score;
      return b.cells.length.compareTo(a.cells.length);
    });
    final best = _blockScore(candidates.first, existing, occupied, cols, rows, mask);
    if (mustBlock && best <= 0) return null;
    final top = candidates
        .where((piece) => _blockScore(piece, existing, occupied, cols, rows, mask) >= best)
        .toList();
    return top[rng.nextInt(top.length)];
  }

  static ArrowPiece? _placeBlocker({
    required int id,
    required int cols,
    required int rows,
    required Set<Cell> mask,
    required Set<Cell> occupied,
    required List<ArrowPiece> existing,
    required Random rng,
    required bool allowBend,
  }) {
    final free = existing
        .where((arrow) => _pathClear(arrow.head, arrow.dir, cols, rows, mask, occupied))
        .toList()
      ..shuffle(rng);
    for (final target in free) {
      final pathCells = <Cell>[];
      var cursor = target.head.step(target.dir);
      while (_inBounds(cursor, cols, rows)) {
        if (mask.contains(cursor) && !occupied.contains(cursor)) pathCells.add(cursor);
        cursor = cursor.step(target.dir);
      }
      pathCells.shuffle(rng);
      for (final cell in pathCells) {
        final dirs = [...Dir.values]..shuffle(rng);
        for (final dir in dirs) {
          if (_pathClear(cell, dir, cols, rows, mask, occupied) && mask.contains(cell.step(dir))) {
            final grown = _grow(
              head: cell,
              dir: dir,
              length: 2 + rng.nextInt(allowBend ? 3 : 2),
              mask: mask,
              occupied: occupied,
              rng: rng,
              allowBend: allowBend,
            );
            if (grown != null) {
              return ArrowPiece(id: id, cells: grown, dir: dir);
            }
          }
          final head = cell.step(dir);
          if (!mask.contains(head) || occupied.contains(head)) continue;
          if (!_pathClear(head, dir, cols, rows, mask, occupied)) continue;
          return ArrowPiece(id: id, cells: [cell, head], dir: dir);
        }
      }
    }
    return _placeArrow(
      id: id,
      cols: cols,
      rows: rows,
      mask: mask,
      occupied: occupied,
      existing: existing,
      rng: rng,
      allowBend: allowBend,
      mustBlock: true,
    );
  }

  static int _blockScore(
    ArrowPiece candidate,
    List<ArrowPiece> existing,
    Set<Cell> occupied,
    int cols,
    int rows,
    Set<Cell> mask,
  ) {
    final blocked = {...occupied, ...candidate.cells};
    var score = 0;
    for (final arrow in existing) {
      final wasFree = _pathClear(arrow.head, arrow.dir, cols, rows, mask, occupied);
      final stillFree = _pathClear(arrow.head, arrow.dir, cols, rows, mask, blocked);
      if (wasFree && !stillFree) score += 1;
    }
    return score;
  }

  static List<Cell>? _grow({
    required Cell head,
    required Dir dir,
    required int length,
    required Set<Cell> mask,
    required Set<Cell> occupied,
    required Random rng,
    required bool allowBend,
  }) {
    final cells = <Cell>[head];
    var cursor = head;
    var growDir = dir.opposite;
    for (var i = 1; i < length; i++) {
      final options = <Dir>[growDir];
      if (allowBend && i > 1) {
        options.addAll(Dir.values.where((item) => item != dir && item != growDir));
      }
      options.shuffle(rng);
      Cell? next;
      Dir? chosen;
      for (final option in options) {
        final candidate = cursor.step(option);
        if (!mask.contains(candidate)) continue;
        if (occupied.contains(candidate) || cells.contains(candidate)) continue;
        next = candidate;
        chosen = option;
        break;
      }
      if (next == null || chosen == null) break;
      cells.insert(0, next);
      cursor = next;
      growDir = chosen;
    }
    if (cells.length < 2) return null;
    return cells;
  }

  static bool _pathClear(
    Cell head,
    Dir dir,
    int cols,
    int rows,
    Set<Cell> mask,
    Set<Cell> occupied,
  ) {
    var cursor = head.step(dir);
    while (_inBounds(cursor, cols, rows)) {
      if (mask.contains(cursor) && occupied.contains(cursor)) return false;
      cursor = cursor.step(dir);
    }
    return true;
  }

  static bool _inBounds(Cell cell, int cols, int rows) =>
      cell.x >= 0 && cell.y >= 0 && cell.x < cols && cell.y < rows;

  static Level _fallback(int index) {
    final cols = index < 29 ? 7 : 8;
    final rows = index < 29 ? 7 : 9;
    final mask = BoardMask.forLevel(index: index, cols: cols, rows: rows);
    if (index >= 29) {
      final arrows = <ArrowPiece>[];
      var id = 0;
      for (final cell in mask) {
        if (arrows.length >= 10) break;
        for (final dir in Dir.values) {
          final head = cell.step(dir);
          if (mask.contains(head) &&
              arrows.every((arrow) => !arrow.cells.contains(cell) && !arrow.cells.contains(head))) {
            arrows.add(ArrowPiece(id: id, cells: [cell, head], dir: dir));
            id += 1;
            break;
          }
        }
      }
      final shaped = Level(
        index: index,
        cols: cols,
        rows: rows,
        mask: mask,
        difficulty: 'Hard',
        arrows: arrows,
      );
      if (arrows.length >= 8 && BoardState(shaped).isSolvable) return shaped;
    }
    return Level(
      index: index,
      cols: 7,
      rows: 7,
      difficulty: index < 6 ? 'Easy' : 'Normal',
      arrows: const [
        ArrowPiece(id: 0, cells: [Cell(1, 0), Cell(0, 0)], dir: Dir.left),
        ArrowPiece(id: 1, cells: [Cell(0, 2), Cell(0, 1)], dir: Dir.up),
        ArrowPiece(id: 2, cells: [Cell(0, 4), Cell(0, 3)], dir: Dir.up),
        ArrowPiece(id: 3, cells: [Cell(2, 1), Cell(1, 1)], dir: Dir.left),
        ArrowPiece(id: 4, cells: [Cell(5, 0), Cell(6, 0)], dir: Dir.right),
        ArrowPiece(id: 5, cells: [Cell(6, 2), Cell(6, 1)], dir: Dir.up),
        ArrowPiece(id: 6, cells: [Cell(4, 1), Cell(5, 1)], dir: Dir.right),
        ArrowPiece(id: 7, cells: [Cell(3, 0), Cell(2, 0)], dir: Dir.left),
        ArrowPiece(id: 8, cells: [Cell(3, 2), Cell(3, 1)], dir: Dir.up),
        ArrowPiece(id: 9, cells: [Cell(3, 4), Cell(3, 3)], dir: Dir.up),
        ArrowPiece(id: 10, cells: [Cell(6, 4), Cell(6, 3)], dir: Dir.up),
        ArrowPiece(id: 11, cells: [Cell(1, 6), Cell(0, 6)], dir: Dir.left),
      ],
    );
  }
}
