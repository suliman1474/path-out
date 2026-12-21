import 'dart:math';

import 'models.dart';

class LevelCatalog {
  static const int count = 80;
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
  ];

  static List<Level> get all => [
        for (var i = 0; i < count; i++) byIndex(i),
      ];

  static String chapterName(int index) {
    final chapter = (index.clamp(0, count - 1) ~/ 10).clamp(0, chapterNames.length - 1);
    return chapterNames[chapter];
  }

  static Level byIndex(int index) {
    final safe = index.clamp(0, count - 1);
    return _cache.putIfAbsent(safe, () => build(safe));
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
    return best ?? _fallback(index);
  }

  static int _maxFree(int index) {
    if (index < 5) return 4;
    if (index < 15) return 2;
    if (index < 30) return 2;
    return 3;
  }

  static Level? _tryBuild({
    required int index,
    required int seed,
    bool daily = false,
  }) {
    final rng = Random(seed);
    final cols = daily
        ? 8
        : index < 5
            ? 6
            : index < 18
                ? 7
                : index < 40
                    ? 8
                    : 9;
    final rows = daily ? 9 : (index < 10 ? cols : cols + 1);
    final target = daily
        ? 22
        : index < 5
            ? 11
            : index < 12
                ? 16
                : index < 30
                    ? 20
                    : index < 52
                        ? 22
                        : 26;
    final occupied = <Cell>{};
    final arrows = <ArrowPiece>[];
    final allowBend = daily || index >= 1;

    final maxFree = _maxFree(daily ? 29 : index);
    final minFill = max(8, target - 6);
    for (var id = 0; id < target + 10; id++) {
      var piece = _placeArrow(
        id: id,
        cols: cols,
        rows: rows,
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
          occupied: occupied,
          existing: arrows,
          rng: rng,
          allowBend: allowBend,
        );
      }
      if (piece == null) break;
      arrows.add(piece);
      occupied.addAll(piece.cells);
      if (arrows.length >= minFill && _freeCount(arrows, cols, rows) <= maxFree) {
        break;
      }
    }

    var nextId = arrows.length;
    while (arrows.length >= minFill &&
        _freeCount(arrows, cols, rows) > maxFree &&
        nextId < target + 12) {
      final blocker = _placeBlocker(
        id: nextId,
        cols: cols,
        rows: rows,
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
      difficulty: daily
          ? 'Daily'
          : index < 5
              ? 'Easy'
              : index < 20
                  ? 'Normal'
                  : index < 45
                      ? 'Hard'
                      : 'Expert',
    );
    final board = BoardState(level);
    if (!board.isSolvable) return null;
    return level;
  }

  static int _freeCount(List<ArrowPiece> arrows, int cols, int rows) {
    final level = Level(
      index: 0,
      cols: cols,
      rows: rows,
      arrows: arrows,
      difficulty: 'Easy',
    );
    final board = BoardState(level);
    return board.liveArrows.where(board.canExit).length;
  }

  static ArrowPiece? _placeArrow({
    required int id,
    required int cols,
    required int rows,
    required Set<Cell> occupied,
    required List<ArrowPiece> existing,
    required Random rng,
    required bool allowBend,
    bool mustBlock = false,
  }) {
    final dirs = [...Dir.values]..shuffle(rng);
    final heads = <Cell>[
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++) Cell(x, y),
    ]..shuffle(rng);
    final candidates = <ArrowPiece>[];

    for (final dir in dirs) {
      for (final head in heads) {
        if (occupied.contains(head)) continue;
        if (!_pathClear(head, dir, cols, rows, occupied)) continue;
        if (existing.isNotEmpty && !_inside(head.step(dir), cols, rows)) continue;
        final length = 2 + rng.nextInt(allowBend ? 4 : 3);
        final cells = _grow(
          head: head,
          dir: dir,
          length: length,
          cols: cols,
          rows: rows,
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
      final score = _blockScore(b, existing, occupied, cols, rows)
          .compareTo(_blockScore(a, existing, occupied, cols, rows));
      if (score != 0) return score;
      return b.cells.length.compareTo(a.cells.length);
    });
    final best = _blockScore(candidates.first, existing, occupied, cols, rows);
    if (mustBlock && best <= 0) return null;
    final top = candidates
        .where((piece) => _blockScore(piece, existing, occupied, cols, rows) >= best)
        .toList();
    return top[rng.nextInt(top.length)];
  }

  static ArrowPiece? _placeBlocker({
    required int id,
    required int cols,
    required int rows,
    required Set<Cell> occupied,
    required List<ArrowPiece> existing,
    required Random rng,
    required bool allowBend,
  }) {
    final free = existing
        .where((arrow) => _pathClear(arrow.head, arrow.dir, cols, rows, occupied))
        .toList()
      ..shuffle(rng);
    for (final target in free) {
      final pathCells = <Cell>[];
      var cursor = target.head.step(target.dir);
      while (_inside(cursor, cols, rows)) {
        if (!occupied.contains(cursor)) pathCells.add(cursor);
        cursor = cursor.step(target.dir);
      }
      pathCells.shuffle(rng);
      for (final cell in pathCells) {
        final dirs = [...Dir.values]..shuffle(rng);
        for (final dir in dirs) {
          if (_pathClear(cell, dir, cols, rows, occupied) &&
              _inside(cell.step(dir), cols, rows)) {
            final grown = _grow(
              head: cell,
              dir: dir,
              length: 2 + rng.nextInt(allowBend ? 3 : 2),
              cols: cols,
              rows: rows,
              occupied: occupied,
              rng: rng,
              allowBend: allowBend,
            );
            if (grown != null) {
              return ArrowPiece(id: id, cells: grown, dir: dir);
            }
          }
          final head = cell.step(dir);
          if (!_inside(head, cols, rows) || occupied.contains(head)) continue;
          if (!_pathClear(head, dir, cols, rows, occupied)) continue;
          return ArrowPiece(id: id, cells: [cell, head], dir: dir);
        }
      }
    }
    return _placeArrow(
      id: id,
      cols: cols,
      rows: rows,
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
  ) {
    final blocked = {...occupied, ...candidate.cells};
    var score = 0;
    for (final arrow in existing) {
      final wasFree = _pathClear(arrow.head, arrow.dir, cols, rows, occupied);
      final stillFree = _pathClear(arrow.head, arrow.dir, cols, rows, blocked);
      if (wasFree && !stillFree) score += 1;
    }
    return score;
  }

  static List<Cell>? _grow({
    required Cell head,
    required Dir dir,
    required int length,
    required int cols,
    required int rows,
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
        if (!_inside(candidate, cols, rows)) continue;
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
    Set<Cell> occupied,
  ) {
    var cursor = head.step(dir);
    while (_inside(cursor, cols, rows)) {
      if (occupied.contains(cursor)) return false;
      cursor = cursor.step(dir);
    }
    return true;
  }

  static bool _inside(Cell cell, int cols, int rows) =>
      cell.x >= 0 && cell.y >= 0 && cell.x < cols && cell.y < rows;

  static Level _fallback(int index) {
    return Level(
      index: index,
      cols: 7,
      rows: 7,
      difficulty: index < 5 ? 'Easy' : 'Normal',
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
