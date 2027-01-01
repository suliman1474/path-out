import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../ui/app_theme.dart';

class TideHelpDemo extends StatefulWidget {
  const TideHelpDemo({super.key});

  @override
  State<TideHelpDemo> createState() => _TideHelpDemoState();
}

class _TideHelpDemoState extends State<TideHelpDemo>
    with SingleTickerProviderStateMixin {
  static const _captions = [
    'The red arrowhead marks a tide arrow. The dashed square is the dot it will close.',
    'When the tide arrow leaves, that square becomes a sandbar.',
    'Any arrow whose path crosses the sandbar is blocked. If none can leave, the board is stuck.',
    'Tap one remaining arrow to turn it around. The old tail becomes the new head.',
  ];

  Timer? _timer;
  late final AnimationController _pulse;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )
      ..addListener(() {
        if (_step == 0 && mounted) setState(() {});
      })
      ..repeat(reverse: true);
    _timer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (!mounted) return;
      setState(() => _step = (_step + 1) % _captions.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 168,
          width: double.infinity,
          child: CustomPaint(
            painter: _TideDemoPainter(step: _step, pulse: _pulse.value),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _captions[_step],
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800, height: 1.3),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _captions.length; i++)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == _step ? AppColors.navy : AppColors.line,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TideDemoPainter extends CustomPainter {
  const _TideDemoPainter({required this.step, required this.pulse});

  final int step;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 5;
    const rows = 4;
    final cell = min(size.width / (cols + 0.4), size.height / (rows + 0.3));
    final origin = Offset(
      (size.width - cell * cols) / 2,
      (size.height - cell * rows) / 2,
    );
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    final tileFill = Paint()..color = AppColors.card;
    final tileEdge = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final dot = Paint()..color = AppColors.navy.withValues(alpha: 0.28);
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x * cell + 1.2, y * cell + 1.2, cell - 2.4, cell - 2.4),
          Radius.circular(cell * 0.22),
        );
        canvas.drawRRect(rect, tileFill);
        canvas.drawRRect(rect, tileEdge);
        canvas.drawCircle(Offset((x + 0.5) * cell, (y + 0.5) * cell), 2.1, dot);
      }
    }

    if (step == 0) {
      final beat = Curves.easeInOut.transform(pulse);
      final scale = 0.90 + beat * 0.14;
      final markSize = cell * 0.8 * scale;
      final inset = (cell - markSize) / 2;
      final mark = RRect.fromRectAndRadius(
        Rect.fromLTWH(2 * cell + inset, 1 * cell + inset, markSize, markSize),
        Radius.circular(cell * 0.16 * scale),
      );
      canvas.drawRRect(
        mark,
        Paint()
          ..color = AppColors.coral.withValues(alpha: 0.12 + beat * 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * (0.10 + beat * 0.08)
          ..strokeCap = StrokeCap.round,
      );
      _drawDashedRRect(
        canvas,
        mark,
        Paint()
          ..color = AppColors.coral.withValues(alpha: 0.48 + beat * 0.52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 + beat * 1.4
          ..strokeCap = StrokeCap.round,
      );
      _drawLaterMark(
        canvas,
        Offset(2.78 * cell, 1.24 * cell),
        cell,
        scale: 0.88 + beat * 0.22,
      );
    } else {
      final mark = RRect.fromRectAndRadius(
        Rect.fromLTWH(2 * cell + cell * 0.1, 1 * cell + cell * 0.1, cell * 0.8, cell * 0.8),
        Radius.circular(cell * 0.16),
      );
      canvas.drawRRect(mark, Paint()..color = AppColors.coral);
      canvas.drawRRect(
        mark,
        Paint()
          ..color = const Color(0xFFB83D30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    if (step == 0) {
      _arrow(
        canvas,
        cell,
        const [Offset(0, 3), Offset(1, 3)],
        const Offset(1, 0),
        tide: true,
      );
    }

    final turned = step >= 3;
    _arrow(
      canvas,
      cell,
      turned ? const [Offset(2, 2), Offset(2, 3)] : const [Offset(2, 3), Offset(2, 2)],
      turned ? const Offset(0, 1) : const Offset(0, -1),
      blocked: step == 2,
      turning: step == 3,
    );

    canvas.restore();
  }

  void _arrow(
    Canvas canvas,
    double cell,
    List<Offset> cells,
    Offset dir, {
    bool tide = false,
    bool blocked = false,
    bool turning = false,
  }) {
    Offset at(Offset cellPos) => Offset((cellPos.dx + 0.5) * cell, (cellPos.dy + 0.5) * cell);
    final path = Path()..moveTo(at(cells.first).dx, at(cells.first).dy);
    for (final cellPos in cells.skip(1)) {
      path.lineTo(at(cellPos).dx, at(cellPos).dy);
    }
    final color = blocked ? AppColors.coral : AppColors.navy;
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.28
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final head = at(cells.last);
    final tip = head + dir * cell * 0.34;
    final left = head + Offset(-dir.dy, dir.dx) * cell * 0.18;
    final right = head + Offset(dir.dy, -dir.dx) * cell * 0.18;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close(),
      Paint()..color = tide && !blocked ? AppColors.coral : color,
    );
    if (turning) {
      canvas.drawCircle(
        head,
        cell * 0.34,
        Paint()
          ..color = AppColors.gold.withValues(alpha: 0.28)
          ..style = PaintingStyle.fill,
      );
    }
  }

  void _drawLaterMark(Canvas canvas, Offset center, double cell, {double scale = 1}) {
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
      const dash = 5.0;
      const gap = 3.2;
      while (distance < metric.length) {
        final next = min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TideDemoPainter oldDelegate) =>
      oldDelegate.step != step || oldDelegate.pulse != pulse;
}
