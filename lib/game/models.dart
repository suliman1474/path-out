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
  });

  final int id;
  final List<Cell> cells;
  final Dir dir;

  Cell get head => cells.last;
}

class Level {
  const Level({
    required this.index,
    required this.cols,
    required this.rows,
    required this.arrows,
    required this.difficulty,
  });

  final int index;
  final int cols;
  final int rows;
  final List<ArrowPiece> arrows;
  final String difficulty;
}

class BoardState {
  BoardState(this.level) : remaining = {for (final arrow in level.arrows) arrow.id};

  final Level level;
  final Set<int> remaining;

  Iterable<ArrowPiece> get liveArrows =>
      level.arrows.where((arrow) => remaining.contains(arrow.id));

  bool get cleared => remaining.isEmpty;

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
    while (cursor.x >= 0 &&
        cursor.y >= 0 &&
        cursor.x < level.cols &&
        cursor.y < level.rows) {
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

  bool get isSolvable {
    final snapshot = BoardState(level);
    snapshot.remaining
      ..clear()
      ..addAll(remaining);
    while (snapshot.remaining.isNotEmpty) {
      final next = snapshot.firstFreeArrow();
      if (next == null) return false;
      snapshot.remaining.remove(next.id);
    }
    return true;
  }
}
