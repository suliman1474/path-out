enum Dir { up, right, down, left }

extension DirX on Dir {
  int get dx => switch (this) {
        Dir.up => 0,
        Dir.right => 1,
        Dir.down => 0,
        Dir.left => -1,
      };

  int get dy => switch (this) {
        Dir.up => -1,
        Dir.right => 0,
        Dir.down => 1,
        Dir.left => 0,
      };

  Dir get opposite => Dir.values[(index + 2) % 4];
}

class Cell {
  const Cell(this.x, this.y);
  final int x;
  final int y;

  Cell step(Dir dir) => Cell(x + dir.dx, y + dir.dy);

  @override
  bool operator ==(Object other) => other is Cell && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class ArrowPiece {
  const ArrowPiece({
    required this.id,
    required this.cells,
    required this.dir,
    this.tide = false,
    this.sandbar,
    this.turned = false,
  });

  final int id;
  final List<Cell> cells;
  final Dir dir;
  final bool tide;
  final Cell? sandbar;
  final bool turned;

  Cell get head => cells.last;

  ArrowPiece copyWith({
    List<Cell>? cells,
    Dir? dir,
    bool? tide,
    Cell? sandbar,
    bool clearSandbar = false,
    bool? turned,
  }) {
    return ArrowPiece(
      id: id,
      cells: cells ?? this.cells,
      dir: dir ?? this.dir,
      tide: tide ?? this.tide,
      sandbar: clearSandbar ? null : sandbar ?? this.sandbar,
      turned: turned ?? this.turned,
    );
  }

  ArrowPiece reversed() {
    if (cells.length < 2) {
      return copyWith(dir: dir.opposite, turned: !turned);
    }
    final nextCells = cells.reversed.toList();
    final head = nextCells.last;
    final behind = nextCells[nextCells.length - 2];
    final dx = head.x - behind.x;
    final dy = head.y - behind.y;
    final nextDir = Dir.values.firstWhere((item) => item.dx == dx && item.dy == dy);
    return copyWith(cells: nextCells, dir: nextDir, turned: !turned);
  }
}

class Level {
  Level({
    required this.index,
    required this.cols,
    required this.rows,
    required this.arrows,
    required this.difficulty,
    Set<Cell>? mask,
  }) : mask = mask ??
            {
              for (var y = 0; y < rows; y++)
                for (var x = 0; x < cols; x++) Cell(x, y),
            };

  final int index;
  final int cols;
  final int rows;
  final List<ArrowPiece> arrows;
  final String difficulty;
  final Set<Cell> mask;

  bool get isShaped => mask.length < cols * rows;
  bool get hasTides => arrows.any((arrow) => arrow.tide);

  bool inBounds(Cell cell) =>
      cell.x >= 0 && cell.y >= 0 && cell.x < cols && cell.y < rows;

  bool isPlayable(Cell cell) => mask.contains(cell);
}

class BoardState {
  BoardState(
    this.level, {
    Iterable<int>? remainingIds,
    Iterable<Cell>? sandbars,
    Iterable<int>? turnedIds,
    this.turnsLeft = 1,
    this.adTurnUsed = false,
  }) : remaining = remainingIds == null
            ? {for (final arrow in level.arrows) arrow.id}
            : {
                for (final id in remainingIds)
                  if (level.arrows.any((arrow) => arrow.id == id)) id,
              } {
    for (final arrow in level.arrows) {
      _pieces[arrow.id] = arrow;
    }
    if (sandbars != null) this.sandbars.addAll(sandbars);
    if (turnedIds != null) {
      for (final id in turnedIds) {
        final arrow = _pieces[id];
        if (arrow != null && remaining.contains(id) && !arrow.turned) {
          _pieces[id] = arrow.reversed();
        }
      }
    }
  }

  final Level level;
  final Set<int> remaining;
  final Set<Cell> sandbars = {};
  final Map<int, ArrowPiece> _pieces = {};
  int turnsLeft;
  bool adTurnUsed;

  Iterable<ArrowPiece> get liveArrows => remaining.map(arrowById);

  Iterable<Cell> get pendingSandbars => [
        for (final arrow in liveArrows)
          if (arrow.tide && arrow.sandbar != null) arrow.sandbar!,
      ];

  bool get cleared => remaining.isEmpty;
  bool get stuck => remaining.isNotEmpty && firstFreeArrow() == null;
  bool get fresh =>
      remaining.length == level.arrows.length &&
      sandbars.isEmpty &&
      turnsLeft == 1 &&
      !adTurnUsed &&
      liveArrows.every((arrow) => !arrow.turned);

  bool get canOfferAdTurn => stuck && turnsLeft <= 0 && !adTurnUsed;

  ArrowPiece arrowById(int id) => _pieces[id]!;

  Map<Cell, int> occupancy() {
    final map = <Cell, int>{};
    for (final arrow in liveArrows) {
      for (final cell in arrow.cells) {
        map[cell] = arrow.id;
      }
    }
    return map;
  }

  bool canExit(ArrowPiece arrow) {
    final occupied = occupancy();
    var cursor = arrow.head.step(arrow.dir);
    while (level.inBounds(cursor)) {
      if (sandbars.contains(cursor)) return false;
      final blocker = occupied[cursor];
      if (blocker != null && blocker != arrow.id) return false;
      cursor = cursor.step(arrow.dir);
    }
    return true;
  }

  ArrowPiece? arrowAt(Cell cell) {
    for (final arrow in liveArrows) {
      if (arrow.cells.contains(cell)) return arrow;
    }
    return null;
  }

  ArrowPiece? firstFreeArrow() {
    for (final arrow in liveArrows) {
      if (canExit(arrow)) return arrow;
    }
    return null;
  }

  void release(int id) {
    final arrow = _pieces[id];
    if (arrow == null || !remaining.contains(id)) return;
    remaining.remove(id);
    final bar = arrow.sandbar;
    if (arrow.tide && bar != null) sandbars.add(bar);
  }

  bool reverse(int id) {
    if (turnsLeft <= 0 || !remaining.contains(id)) return false;
    _pieces[id] = _pieces[id]!.reversed();
    turnsLeft -= 1;
    return true;
  }

  bool grantAdTurn() {
    if (!canOfferAdTurn) return false;
    adTurnUsed = true;
    turnsLeft = 1;
    return true;
  }

  BoardState clone() {
    return BoardState(
      level,
      remainingIds: remaining,
      sandbars: sandbars,
      turnedIds: [
        for (final arrow in liveArrows)
          if (arrow.turned) arrow.id,
      ],
      turnsLeft: turnsLeft,
      adTurnUsed: adTurnUsed,
    );
  }

  String get fingerprint {
    final ids = remaining.toList()..sort();
    final bars = sandbars.map((cell) => '${cell.x},${cell.y}').toList()..sort();
    final turned = [
      for (final arrow in liveArrows)
        if (arrow.turned) arrow.id,
    ]..sort();
    return '${ids.join(',')}|${bars.join(';')}|${turned.join(',')}';
  }

  bool get isSolvable {
    if (_greedyClears()) return true;
    if (!level.hasTides && sandbars.isEmpty) return false;
    return _solve(<String>{});
  }

  bool _greedyClears() {
    final snapshot = clone();
    while (snapshot.remaining.isNotEmpty) {
      final next = snapshot.firstFreeArrow();
      if (next == null) return false;
      snapshot.release(next.id);
    }
    return true;
  }

  bool _solve(Set<String> failed) {
    if (cleared) return true;
    final key = fingerprint;
    if (failed.contains(key)) return false;
    for (final arrow in liveArrows) {
      if (!canExit(arrow)) continue;
      final next = clone()..release(arrow.id);
      if (next._solve(failed)) return true;
    }
    failed.add(key);
    return false;
  }
}
