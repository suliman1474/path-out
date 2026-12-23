import 'models.dart';

class BoardMask {
  static Set<Cell> full(int cols, int rows) => {
        for (var y = 0; y < rows; y++)
          for (var x = 0; x < cols; x++) Cell(x, y),
      };

  static Set<Cell> forLevel({
    required int index,
    required int cols,
    required int rows,
    bool daily = false,
  }) {
    if (!daily && index < 29) return full(cols, rows);
    if (!daily && _usesPicture(index)) {
      final picture = _pictureFor(index, cols, rows);
      if (picture.length >= 18) return picture;
    }
    final kind = daily ? 4 : (index - 29) % 8;
    final mask = switch (kind) {
      0 => plus(cols, rows),
      1 => diamond(cols, rows),
      2 => ell(cols, rows),
      3 => horseshoe(cols, rows),
      4 => ring(cols, rows),
      5 => stairs(cols, rows),
      6 => islands(cols, rows),
      _ => cutCorners(cols, rows),
    };
    return mask.length >= 18 ? mask : cutCorners(cols, rows);
  }

  static bool _usesPicture(int index) => index >= 70 && (index - 70) % 3 == 0;

  static Set<Cell> _pictureFor(int index, int cols, int rows) {
    final chapter = index ~/ 10;
    if (chapter < 10) return heart(cols, rows);
    if (chapter < 13) return fish(cols, rows);
    if (chapter < 16) return bird(cols, rows);
    return cat(cols, rows);
  }

  static Set<Cell> plus(int cols, int rows) {
    final cx = cols ~/ 2;
    final cy = rows ~/ 2;
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if ((x - cx).abs() <= 1 || (y - cy).abs() <= 1) Cell(x, y),
    };
  }

  static Set<Cell> diamond(int cols, int rows) {
    final cx = (cols - 1) / 2;
    final cy = (rows - 1) / 2;
    final radius = (cols + rows) / 4.1;
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if ((x - cx).abs() + (y - cy).abs() <= radius) Cell(x, y),
    };
  }

  static Set<Cell> ell(int cols, int rows) {
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (x <= 2 || y >= rows - 3) Cell(x, y),
    };
  }

  static Set<Cell> horseshoe(int cols, int rows) {
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (x <= 1 || x >= cols - 2 || y >= rows - 2) Cell(x, y),
    };
  }

  static Set<Cell> ring(int cols, int rows) {
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (x == 0 || y == 0 || x == cols - 1 || y == rows - 1 || x == 1 || y == 1 || x == cols - 2 || y == rows - 2)
            Cell(x, y),
    };
  }

  static Set<Cell> stairs(int cols, int rows) {
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (x <= (y * cols / rows).floor() + 2) Cell(x, y),
    };
  }

  static Set<Cell> islands(int cols, int rows) {
    final mid = cols ~/ 2;
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (x < mid - 1 || x > mid) Cell(x, y),
    };
  }

  static Set<Cell> cutCorners(int cols, int rows) {
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (!((x == 0 || x == cols - 1) && (y == 0 || y == rows - 1)) &&
              !((x <= 1 || x >= cols - 2) && (y <= 1 || y >= rows - 2) && (x == 0 || x == cols - 1 || y == 0 || y == rows - 1)))
            Cell(x, y),
    };
  }

  static Set<Cell> heart(int cols, int rows) => _fromPattern(cols, rows, const [
        '.##...##.',
        '.###.###.',
        '#########',
        '#########',
        '#########',
        '.#######.',
        '..#####..',
        '...###...',
        '....#....',
        '.........',
      ]);

  static Set<Cell> fish(int cols, int rows) => _fromPattern(cols, rows, const [
        '.........',
        '.....#...',
        '#..#####.',
        '##.######',
        '#########',
        '##.######',
        '#..#####.',
        '.....#...',
        '.........',
        '.........',
      ]);

  static Set<Cell> bird(int cols, int rows) => _fromPattern(cols, rows, const [
        '.......#.',
        '......###',
        '##...####',
        '###.#####',
        '.#######.',
        '..#####..',
        '...###.#.',
        '....#....',
        '.........',
        '.........',
      ]);

  static Set<Cell> cat(int cols, int rows) => _fromPattern(cols, rows, const [
        '.#.....#.',
        '###...###',
        '.#######.',
        '.##.#.##.',
        '.#######.',
        '..#####..',
        '.#######.',
        '.#######.',
        '..#...#.#',
        '......#..',
      ]);

  static Set<Cell> _fromPattern(int cols, int rows, List<String> pattern) {
    final srcRows = pattern.length;
    final srcCols = pattern.first.length;
    return {
      for (var y = 0; y < rows; y++)
        for (var x = 0; x < cols; x++)
          if (pattern[(y * srcRows / rows).floor()][(x * srcCols / cols).floor()] == '#')
            Cell(x, y),
    };
  }
}
