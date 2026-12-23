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
}
