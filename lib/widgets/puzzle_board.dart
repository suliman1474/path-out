import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/models.dart';
import '../ui/app_theme.dart';

class PuzzleBoard extends StatefulWidget {
  const PuzzleBoard({
    super.key,
    required this.board,
    required this.hintId,
    required this.onTapArrow,
    this.turning = false,
  });

  final BoardState board;
  final int? hintId;
  final ValueChanged<int> onTapArrow;
  final bool turning;

  @override
  State<PuzzleBoard> createState() => PuzzleBoardState();
}

class PuzzleBoardState extends State<PuzzleBoard> with TickerProviderStateMixin {
  final Map<int, AnimationController> _exits = {};
  late final AnimationController _pulse;
  AnimationController? _shake;
  int? _shakeId;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addListener(() {
        if (_pulsing) setState(() {});
      });
    if (_pulsing) _pulse.repeat(reverse: true);
  }

  bool get _pulsing =>
      widget.hintId != null ||
      widget.turning ||
      widget.board.pendingSandbars.isNotEmpty;

  @override
  void didUpdateWidget(covariant PuzzleBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_pulsing && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!_pulsing && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  Future<void> playExit(int id) async {
    final arrow = widget.board.arrowById(id);
    _exits.remove(id)?.dispose();
    final controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 700 + (arrow.cells.length - 2) * 80),
    );
    _exits[id] = controller;
    controller.addListener(() {
      if (mounted) setState(() {});
    });
    try {
      await controller.forward();
    } on TickerCanceled {
      return;
    }
    if (_exits[id] == controller) {
      controller.dispose();
      _exits.remove(id);
    }
  }

  void resetMotion() {
    for (final controller in _exits.values) {
      controller.dispose();
    }
    _exits.clear();
    _shake?.dispose();
    _shake = null;
    _shakeId = null;
    if (mounted) setState(() {});
  }

  Future<void> playBlocked(int id) async {
    _shake?.dispose();
    _shakeId = id;
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addListener(() => setState(() {}));
    HapticFeedback.mediumImpact();
    await _shake!.forward();
    _shake?.dispose();
    _shake = null;
    _shakeId = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controller in _exits.values) {
      controller.dispose();
    }
    _shake?.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final level = widget.board.level;
        final cell = min(
          constraints.maxWidth / (level.cols + 0.72),
          constraints.maxHeight / (level.rows + 0.72),
        );
        final boardWidth = cell * level.cols;
        final boardHeight = cell * level.rows;
        final origin = Offset(
          (constraints.maxWidth - boardWidth) / 2,
          (constraints.maxHeight - boardHeight) / 2,
        );
        return GestureDetector(
          onTapDown: (details) {
            final local = details.localPosition - origin;
            if (local.dx < 0 || local.dy < 0) return;
            final x = (local.dx / cell).floor();
            final y = (local.dy / cell).floor();
            if (x >= level.cols || y >= level.rows) return;
            final arrow = widget.board.arrowAt(Cell(x, y));
            if (arrow != null) widget.onTapArrow(arrow.id);
          },
          child: ClipRect(
            child: CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _BoardPainter(
                board: widget.board,
                cell: cell,
                origin: origin,
                hintId: widget.hintId,
                turning: widget.turning,
                pulse: _pulse.value,
                exits: {
                  for (final entry in _exits.entries)
                    entry.key: Curves.easeInOutCubic.transform(entry.value.value),
                },
                shakeId: _shakeId,
                shake: _shake?.value ?? 0,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.board,
    required this.cell,
    required this.origin,
    required this.hintId,
    required this.turning,
    required this.pulse,
    required this.exits,
    required this.shakeId,
    required this.shake,
  });

  final BoardState board;
  final double cell;
  final Offset origin;
  final int? hintId;
  final bool turning;
  final double pulse;
  final Map<int, double> exits;
  final int? shakeId;
  final double shake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    if (board.level.isShaped) {
      _drawShapedBoard(canvas);
    } else {
      final dot = Paint()..color = AppColors.navy.withValues(alpha: 0.28);
      final startX = -origin.dx;
      final startY = -origin.dy;
      for (var y = startY; y < size.height - origin.dy; y += cell * 0.72) {
        for (var x = startX; x < size.width - origin.dx; x += cell * 0.72) {
          canvas.drawCircle(Offset(x + cell * 0.36, y + cell * 0.36), 2.4, dot);
        }
      }
    }

    _drawPendingSandbars(canvas);
    _drawSandbars(canvas);

    for (final arrow in board.liveArrows) {
      _drawArrow(canvas, arrow);
    }
    for (final id in exits.keys) {
      if (board.remaining.contains(id)) continue;
      _drawArrow(canvas, board.arrowById(id));
    }
    canvas.restore();
  }

  Offset _cellCenter(Cell cellPos) =>
      Offset((cellPos.x + 0.5) * cell, (cellPos.y + 0.5) * cell);

  RRect _cellTile(Cell cellPos, {double scale = 1}) {
    final size = cell * 0.84 * scale;
    final inset = (cell - size) / 2;
    return RRect.fromRectAndRadius(
      Rect.fromLTWH(
        cellPos.x * cell + inset,
        cellPos.y * cell + inset,
        size,
        size,
      ),
      Radius.circular(cell * 0.18 * scale),
    );
  }

  void _drawPendingSandbars(Canvas canvas) {
    final beat = Curves.easeInOut.transform(pulse);
    final scale = 0.90 + beat * 0.14;
    final glow = Paint()
      ..color = AppColors.coral.withValues(alpha: 0.12 + beat * 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * (0.10 + beat * 0.08)
      ..strokeCap = StrokeCap.round;
    final edge = Paint()
      ..color = AppColors.coral.withValues(alpha: 0.48 + beat * 0.52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 + beat * 1.6
      ..strokeCap = StrokeCap.round;
    for (final cellPos in board.pendingSandbars) {
      if (board.sandbars.contains(cellPos)) continue;
      final tile = _cellTile(cellPos, scale: scale);
      canvas.drawRRect(tile, glow);
      _drawDashedRRect(canvas, tile, edge);
      _drawLaterMark(
        canvas,
        Offset(
          (cellPos.x + 0.78) * cell,
          (cellPos.y + 0.24) * cell,
        ),
        scale: 0.88 + beat * 0.22,
      );
    }
  }

  void _drawLaterMark(Canvas canvas, Offset center, {double scale = 1}) {
    final s = cell * 0.09 * scale;
    final paint = Paint()..color = AppColors.coral;
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - s, center.dy - s * 1.15)
        ..lineTo(center.dx + s, center.dy - s * 1.15)
        ..lineTo(center.dx, center.dy)
        ..close(),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - s, center.dy + s * 1.15)
        ..lineTo(center.dx + s, center.dy + s * 1.15)
        ..lineTo(center.dx, center.dy)
        ..close(),
      paint,
    );
  }

  void _drawDashedRRect(Canvas canvas, RRect rrect, Paint paint) {
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      const dash = 5.5;
      const gap = 3.6;
      while (distance < metric.length) {
        final next = min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  void _drawSandbars(Canvas canvas) {
    final fill = Paint()..color = AppColors.coral;
    final edge = Paint()
      ..color = const Color(0xFFB83D30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final cover = Paint()..color = const Color(0xFFB83D30);
    for (final cellPos in board.sandbars) {
      canvas.drawRRect(_cellTile(cellPos), fill);
      canvas.drawRRect(_cellTile(cellPos), edge);
      canvas.drawCircle(_cellCenter(cellPos), cell * 0.10, cover);
    }
  }

  void _drawShapedBoard(Canvas canvas) {
    final fill = Paint()..color = AppColors.card;
    final edge = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    final shadow = Paint()..color = const Color(0x22000000);
    final dot = Paint()..color = AppColors.navy.withValues(alpha: 0.28);
    final radius = Radius.circular(cell * 0.28);
    for (final cellPos in board.level.mask) {
      final rect = Rect.fromLTWH(cellPos.x * cell + 0.6, cellPos.y * cell + 0.6, cell - 1.2, cell - 1.2);
      final tile = RRect.fromRectAndRadius(rect, radius);
      canvas.drawRRect(tile.shift(const Offset(0, 3)), shadow);
      canvas.drawRRect(tile, fill);
      canvas.drawRRect(tile, edge);
      canvas.drawCircle(Offset((cellPos.x + 0.5) * cell, (cellPos.y + 0.5) * cell), 2.2, dot);
    }
  }

  void _drawArrow(Canvas canvas, ArrowPiece arrow) {
    final exit = exits[arrow.id] ?? 0;
    final hinted = hintId == arrow.id;
    final blocked = shakeId == arrow.id;
    final color = blocked
        ? AppColors.coral
        : hinted
            ? AppColors.goldDark
            : AppColors.navy;

    late final Path path;
    late final Offset head;
    late final Offset heading;

    if (exit > 0) {
      final rail = _rail(arrow);
      final body = (arrow.cells.length - 1) * cell;
      final slide = exit * (body + cell * 3.4);
      path = _slice(rail, slide, slide + body);
      head = _atDistance(rail, slide + body);
      final behind = _atDistance(rail, max(0, slide + body - cell * 0.35));
      heading = head - behind;
    } else {
      var dx = 0.0;
      var dy = 0.0;
      if (blocked) {
        final bump = shake < 0.32 ? shake / 0.32 : (1 - (shake - 0.32) / 0.68);
        dx += arrow.dir.dx * bump * cell * 0.16;
        dy += arrow.dir.dy * bump * cell * 0.16;
        final wobble = sin(shake * pi * 7) * 6 * (1 - shake);
        dx += arrow.dir.dx == 0 ? wobble : 0;
        dy += arrow.dir.dy == 0 ? wobble : 0;
      }
      path = Path();
      for (var i = 0; i < arrow.cells.length; i++) {
        final point = Offset(
          (arrow.cells[i].x + 0.5) * cell + dx,
          (arrow.cells[i].y + 0.5) * cell + dy,
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      head = Offset(
        (arrow.head.x + 0.5) * cell + dx,
        (arrow.head.y + 0.5) * cell + dy,
      );
      heading = Offset(arrow.dir.dx.toDouble(), arrow.dir.dy.toDouble());
    }

    final fade = exit < 0.78 ? 1.0 : (1 - (exit - 0.78) / 0.22).clamp(0.0, 1.0);
    canvas.drawPath(
      path.shift(const Offset(0, 2.2)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10 * fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.34
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.32
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dir = heading.distance == 0
        ? Offset(arrow.dir.dx.toDouble(), arrow.dir.dy.toDouble())
        : heading / heading.distance;
    final tip = head + dir * cell * 0.36;
    final left = head + Offset(-dir.dy, dir.dx) * cell * 0.22 - dir * cell * 0.04;
    final right = head + Offset(dir.dy, -dir.dx) * cell * 0.22 - dir * cell * 0.04;
    final headColor = arrow.tide && !blocked ? AppColors.coral : color;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close(),
      Paint()..color = headColor.withValues(alpha: fade),
    );

    if (hinted || (turning && exit == 0)) {
      canvas.drawCircle(
        head,
        cell * (0.30 + pulse * 0.08),
        Paint()
          ..color = AppColors.gold.withValues(alpha: 0.18 + pulse * 0.10)
          ..style = PaintingStyle.fill,
      );
    }
  }

  List<Offset> _rail(ArrowPiece arrow) {
    Offset at(num x, num y) => Offset((x + 0.5) * cell, (y + 0.5) * cell);
    final points = [for (final cellPos in arrow.cells) at(cellPos.x, cellPos.y)];
    var x = arrow.head.x;
    var y = arrow.head.y;
    for (var i = 0; i < arrow.cells.length + 6; i++) {
      x += arrow.dir.dx;
      y += arrow.dir.dy;
      points.add(at(x, y));
    }
    return points;
  }

  Path _slice(List<Offset> points, double start, double end) {
    final path = Path();
    const step = 3.5;
    var distance = start;
    var first = true;
    while (distance < end) {
      final point = _atDistance(points, distance);
      if (first) {
        path.moveTo(point.dx, point.dy);
        first = false;
      } else {
        path.lineTo(point.dx, point.dy);
      }
      distance += step;
    }
    final last = _atDistance(points, end);
    if (first) {
      path.moveTo(last.dx, last.dy);
    } else {
      path.lineTo(last.dx, last.dy);
    }
    return path;
  }

  Offset _atDistance(List<Offset> points, double distance) {
    if (distance <= 0) return points.first;
    var left = distance;
    for (var i = 1; i < points.length; i++) {
      final segment = (points[i] - points[i - 1]).distance;
      if (left <= segment) {
        final t = segment == 0 ? 0.0 : left / segment;
        return Offset.lerp(points[i - 1], points[i], t)!;
      }
      left -= segment;
    }
    return points.last;
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) => true;
}
