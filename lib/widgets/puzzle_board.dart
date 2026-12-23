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
  });

  final BoardState board;
  final int? hintId;
  final ValueChanged<int> onTapArrow;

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
        if (widget.hintId != null) setState(() {});
      });
    if (widget.hintId != null) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant PuzzleBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintId != null && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (widget.hintId == null && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  Future<void> playExit(int id) async {
    final arrow = widget.board.level.arrows.firstWhere((item) => item.id == id);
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
          constraints.maxWidth / (level.cols + 1.6),
          constraints.maxHeight / (level.rows + 1.6),
        );
        final pad = cell * 1.15;
        final boardWidth = cell * level.cols;
        final boardHeight = cell * level.rows;
        return Center(
          child: GestureDetector(
            onTapDown: (details) {
              final local = details.localPosition - Offset(pad, pad);
              if (local.dx < 0 || local.dy < 0) return;
              final x = (local.dx / cell).floor();
              final y = (local.dy / cell).floor();
              final arrow = widget.board.arrowAt(Cell(x, y));
              if (arrow != null) widget.onTapArrow(arrow.id);
            },
            child: ClipRect(
              child: CustomPaint(
                size: Size(boardWidth + pad * 2, boardHeight + pad * 2),
                painter: _BoardPainter(
                  board: widget.board,
                  cell: cell,
                  pad: pad,
                  hintId: widget.hintId,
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
    required this.pad,
    required this.hintId,
    required this.pulse,
    required this.exits,
    required this.shakeId,
    required this.shake,
  });

  final BoardState board;
  final double cell;
  final double pad;
  final int? hintId;
  final double pulse;
  final Map<int, double> exits;
  final int? shakeId;
  final double shake;

  @override
  void paint(Canvas canvas, Size size) {
    final boardSize = Size(cell * board.level.cols, cell * board.level.rows);
    canvas.save();
    canvas.translate(pad, pad);

    if (board.level.isShaped) {
      _drawShapedBoard(canvas);
    } else {
      final rrect = RRect.fromRectAndRadius(
        Offset.zero & boardSize,
        const Radius.circular(28),
      );
      canvas.drawRRect(
        rrect.shift(const Offset(0, 6)),
        Paint()..color = const Color(0x22000000),
      );
      canvas.drawRRect(rrect, Paint()..color = AppColors.card);
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = const Color(0xFFE7D3B0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );

      canvas.save();
      canvas.clipRRect(rrect);
      final dot = Paint()..color = const Color(0xFFD9CBB8);
      for (var y = 0; y < board.level.rows; y++) {
        for (var x = 0; x < board.level.cols; x++) {
          canvas.drawCircle(Offset((x + 0.5) * cell, (y + 0.5) * cell), 2.2, dot);
        }
      }
      canvas.restore();
    }

    for (final arrow in board.liveArrows) {
      _drawArrow(canvas, arrow);
    }
    for (final id in exits.keys) {
      if (board.remaining.contains(id)) continue;
      ArrowPiece? leaving;
      for (final arrow in board.level.arrows) {
        if (arrow.id == id) {
          leaving = arrow;
          break;
        }
      }
      if (leaving != null) _drawArrow(canvas, leaving);
    }
    canvas.restore();
  }

  void _drawShapedBoard(Canvas canvas) {
    final fill = Paint()..color = AppColors.card;
    final edge = Paint()
      ..color = const Color(0xFFE7D3B0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    final shadow = Paint()..color = const Color(0x22000000);
    final dot = Paint()..color = const Color(0xFFD9CBB8);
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
            ? AppColors.teal
            : AppColors.ink;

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
        ..strokeWidth = cell * 0.22
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.20
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dir = heading.distance == 0
        ? Offset(arrow.dir.dx.toDouble(), arrow.dir.dy.toDouble())
        : heading / heading.distance;
    final tip = head + dir * cell * 0.30;
    final left = head + Offset(-dir.dy, dir.dx) * cell * 0.17 - dir * cell * 0.04;
    final right = head + Offset(dir.dy, -dir.dx) * cell * 0.17 - dir * cell * 0.04;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close(),
      Paint()..color = color.withValues(alpha: fade),
    );

    if (hinted) {
      canvas.drawCircle(
        head,
        cell * (0.30 + pulse * 0.08),
        Paint()
          ..color = AppColors.teal.withValues(alpha: 0.14 + pulse * 0.10)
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
