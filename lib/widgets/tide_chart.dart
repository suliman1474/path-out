import 'dart:math';

import 'package:flutter/material.dart';

import '../game/economy.dart';
import '../ui/app_theme.dart';

class OceanScene extends StatelessWidget {
  const OceanScene({
    super.key,
    required this.child,
    this.wash = OceanWash.home,
  });

  final Widget child;
  final OceanWash wash;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/ocean_boat_bg.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
        ),
        if (wash != OceanWash.none)
          DecoratedBox(
            decoration: BoxDecoration(gradient: wash.gradient),
          ),
        child,
      ],
    );
  }
}

enum OceanWash { none, home, map }

extension on OceanWash {
  LinearGradient get gradient {
    switch (this) {
      case OceanWash.home:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x8CF3E6C8),
            Color(0x2EF3E6C8),
            Color(0x1412384F),
          ],
          stops: [0, 0.42, 1],
        );
      case OceanWash.map:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xB8F3E6C8),
            Color(0x73F3E6C8),
            Color(0x8CF3E6C8),
          ],
        );
      case OceanWash.none:
        return const LinearGradient(colors: [Colors.transparent, Colors.transparent]);
    }
  }
}

class ChartScaffold extends StatelessWidget {
  const ChartScaffold({
    super.key,
    required this.child,
    this.wash = OceanWash.home,
  });

  final Widget child;
  final OceanWash wash;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF12384F),
      body: OceanScene(wash: wash, child: child),
    );
  }
}

class ChartPaperPainter extends CustomPainter {
  const ChartPaperPainter({this.waves = false});

  final bool waves;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.parchment);
    if (!waves) return;
    final wave = Paint()
      ..color = AppColors.navy.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (var i = 0; i < 9; i++) {
      final y = size.height * (0.18 + i * 0.08);
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x < size.width; x += 28) {
        path.quadraticBezierTo(x + 14, y - 5, x + 28, y);
      }
      canvas.drawPath(path, wave);
    }
  }

  @override
  bool shouldRepaint(covariant ChartPaperPainter oldDelegate) => oldDelegate.waves != waves;
}

class RopeBorderPainter extends CustomPainter {
  const RopeBorderPainter({
    required this.radius,
    this.color = AppColors.gold,
    this.twist = AppColors.goldDark,
  });

  final double radius;
  final Color color;
  final Color twist;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(2.4, 2.4, size.width - 4.8, size.height - 4.8),
      Radius.circular(radius),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.2,
    );
    final path = Path()..addRRect(rect);
    final tick = Paint()
      ..color = twist.withValues(alpha: 0.85)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final tangent = metric.getTangentForOffset(d);
        if (tangent != null) {
          final n = Offset(-tangent.vector.dy, tangent.vector.dx);
          final dir = n.distance == 0 ? Offset.zero : n / n.distance;
          canvas.drawLine(
            tangent.position - dir * 2.4 - tangent.vector * 1.6,
            tangent.position + dir * 2.4 + tangent.vector * 1.6,
            tick,
          );
        }
        d += 7.5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant RopeBorderPainter oldDelegate) {
    return oldDelegate.radius != radius || oldDelegate.color != color;
  }
}

class CompassRose extends StatelessWidget {
  const CompassRose({super.key, this.size = 68});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _CompassPainter(),
    );
  }
}

class LifeHearts extends StatelessWidget {
  const LifeHearts({
    super.key,
    required this.lives,
    this.size = 26,
    this.refill,
    this.light = false,
  });

  final int lives;
  final double size;
  final LivesSnapshot? refill;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final wait = refill?.timeUntilNext(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(Economy.maxLives, (index) {
            final alive = index < lives;
            return Padding(
              padding: const EdgeInsets.only(left: 3),
              child: Icon(
                alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: alive ? AppColors.coral : (light ? AppColors.parchment.withValues(alpha: 0.45) : AppColors.line),
                size: size,
              ),
            );
          }),
        ),
        if (wait != null)
          Text(
            Economy.formatWait(wait),
            style: chartCaption(size: 11, color: light ? AppColors.parchment : AppColors.muted),
          ),
      ],
    );
  }
}

class ChartButton extends StatefulWidget {
  const ChartButton({
    super.key,
    required this.label,
    required this.onTap,
    this.primary = true,
    this.icon,
    this.badge,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;
  final IconData? icon;
  final String? badge;

  @override
  State<ChartButton> createState() => _ChartButtonState();
}

class _ChartButtonState extends State<ChartButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final fill = widget.primary ? AppColors.navy : const Color(0xD1F3E6C8);
    final ink = widget.primary ? AppColors.parchment : AppColors.navy;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(28),
              border: widget.primary ? null : Border.all(color: AppColors.rope, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navyDeep.withValues(alpha: 0.28),
                  offset: Offset(0, _down ? 1 : 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: ink, size: 22),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      widget.label,
                      style: gameTitle(size: 20, color: ink).copyWith(letterSpacing: 1.1),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.badge != null)
            Positioned(
              top: -6,
              right: -4,
              child: Container(
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.navy, width: 1.6),
                ),
                child: Text(
                  widget.badge!,
                  style: gameTitle(size: 13, color: AppColors.navy),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ChartNavButton extends StatelessWidget {
  const ChartNavButton({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.filled = false,
    this.leading,
    this.trailing,
  });

  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final bool filled;
  final IconData? leading;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? AppColors.navy : (enabled ? AppColors.card : const Color(0xFFE4E0D6));
    final fg = filled ? AppColors.parchment : (enabled ? AppColors.navy : AppColors.muted);
    return Opacity(
      opacity: enabled || filled ? 1 : 0.7,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: filled ? AppColors.navy : AppColors.line, width: 1.6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                Icon(leading, size: 16, color: fg),
                const SizedBox(width: 4),
              ],
              Text(label, style: chartCaption(size: 13, color: fg)),
              if (trailing != null) ...[
                const SizedBox(width: 4),
                Icon(trailing, size: 16, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class VoyageFooter extends StatelessWidget {
  const VoyageFooter({super.key, this.height = 124});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const CustomPaint(painter: _FooterPainter()),
    );
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final paint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = -pi / 2 + i * pi / 4;
      final outer = i.isEven ? r * 0.92 : r * 0.58;
      canvas.drawLine(c, c + Offset(cos(a), sin(a)) * outer, paint);
    }
    canvas.drawCircle(c, 3.4, Paint()..color = AppColors.navy);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FooterPainter extends CustomPainter {
  const _FooterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.navy);
    final rope = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(0, 4), Offset(size.width, 4), rope);
    final ink = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final divider = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(size.width / 3, 22), Offset(size.width / 3, size.height - 16), divider);
    canvas.drawLine(Offset(size.width * 2 / 3, 22), Offset(size.width * 2 / 3, size.height - 16), divider);
    _ship(canvas, Offset(size.width * 0.18, size.height * 0.58), ink);
    _light(canvas, Offset(size.width * 0.50, size.height * 0.54), ink);
    _waves(canvas, Offset(size.width * 0.82, size.height * 0.58), ink);
  }

  void _ship(Canvas canvas, Offset c, Paint paint) {
    final hull = Path()
      ..moveTo(c.dx - 18, c.dy)
      ..lineTo(c.dx + 18, c.dy)
      ..lineTo(c.dx + 11, c.dy + 9)
      ..lineTo(c.dx - 11, c.dy + 9)
      ..close();
    canvas.drawPath(hull, paint);
    canvas.drawLine(c + const Offset(0, -18), c, paint);
    final sail = Path()
      ..moveTo(c.dx, c.dy - 17)
      ..lineTo(c.dx + 12, c.dy - 2)
      ..lineTo(c.dx, c.dy - 2)
      ..close();
    canvas.drawPath(sail, paint);
  }

  void _light(Canvas canvas, Offset c, Paint paint) {
    canvas.drawRect(Rect.fromCenter(center: c + const Offset(0, 6), width: 12, height: 20), paint);
    canvas.drawCircle(c + const Offset(0, -8), 3.4, paint);
    canvas.drawLine(c + const Offset(-8, -2), c + const Offset(8, -2), paint);
  }

  void _waves(Canvas canvas, Offset c, Paint paint) {
    for (var i = 0; i < 3; i++) {
      final y = c.dy - 8 + i * 8;
      final path = Path()..moveTo(c.dx - 20, y);
      path.quadraticBezierTo(c.dx - 10, y - 5, c.dx, y);
      path.quadraticBezierTo(c.dx + 10, y + 5, c.dx + 20, y);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class IslandMark extends StatelessWidget {
  const IslandMark({
    super.key,
    required this.label,
    required this.locked,
    required this.current,
    required this.cleared,
    required this.stars,
    required this.onTap,
  });

  final String label;
  final bool locked;
  final bool current;
  final bool cleared;
  final int stars;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final filled = cleared || current;
    return GestureDetector(
      onTap: locked ? null : onTap,
      child: SizedBox(
        width: 86,
        height: 96,
        child: Column(
          children: [
            CustomPaint(
              painter: _IslandBlobPainter(filled: filled),
              child: SizedBox(
                width: 78,
                height: 68,
                child: Center(
                  child: Text(
                    label,
                    style: gameTitle(
                      size: 26,
                      color: filled ? AppColors.parchment : AppColors.navy,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                return Icon(
                  Icons.star_rounded,
                  size: 13,
                  color: !locked && index < stars ? AppColors.goldDark : Colors.transparent,
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _IslandBlobPainter extends CustomPainter {
  const _IslandBlobPainter({required this.filled});

  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.42)
      ..cubicTo(size.width * 0.08, size.height * 0.08, size.width * 0.42, size.height * 0.02, size.width * 0.58, size.height * 0.12)
      ..cubicTo(size.width * 0.92, size.height * 0.04, size.width * 1.02, size.height * 0.38, size.width * 0.90, size.height * 0.58)
      ..cubicTo(size.width * 1.00, size.height * 0.92, size.width * 0.62, size.height * 1.02, size.width * 0.42, size.height * 0.90)
      ..cubicTo(size.width * 0.10, size.height * 0.98, size.width * 0.02, size.height * 0.68, size.width * 0.18, size.height * 0.42)
      ..close();
    canvas.drawPath(path.shift(const Offset(0, 2)), Paint()..color = const Color(0x22000000));
    canvas.drawPath(path, Paint()..color = filled ? AppColors.navy : AppColors.parchment);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.navy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  @override
  bool shouldRepaint(covariant _IslandBlobPainter oldDelegate) => oldDelegate.filled != filled;
}

class VoyagePathPainter extends CustomPainter {
  const VoyagePathPainter({required this.spots, required this.reached});

  final List<Offset> spots;
  final int reached;

  @override
  void paint(Canvas canvas, Size size) {
    if (spots.length < 2) return;
    for (var i = 0; i < spots.length - 1; i++) {
      final a = Offset(spots[i].dx * size.width, spots[i].dy * size.height);
      final b = Offset(spots[i + 1].dx * size.width, spots[i + 1].dy * size.height);
      final path = Path()..moveTo(a.dx, a.dy);
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      path.quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
      final paint = Paint()
        ..color = AppColors.navy.withValues(alpha: i < reached ? 0.85 : 0.45)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      _dash(canvas, path, paint);
    }
  }

  void _dash(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final next = min(d + 6, metric.length);
        canvas.drawPath(metric.extractPath(d, next), paint);
        d += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant VoyagePathPainter oldDelegate) {
    return oldDelegate.reached != reached;
  }
}

class ChapterWaveLabel extends StatelessWidget {
  const ChapterWaveLabel({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(width: 28, height: 10, child: CustomPaint(painter: _MiniWavePainter())),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(text, style: chartCaption(size: 14, color: AppColors.navy)),
        ),
        const SizedBox(width: 28, height: 10, child: CustomPaint(painter: _MiniWavePainter())),
      ],
    );
  }
}

class _MiniWavePainter extends CustomPainter {
  const _MiniWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()..moveTo(0, size.height * 0.6);
    path.quadraticBezierTo(size.width * 0.25, 0, size.width * 0.5, size.height * 0.6);
    path.quadraticBezierTo(size.width * 0.75, size.height, size.width, size.height * 0.6);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
