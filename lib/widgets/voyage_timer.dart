import 'package:flutter/material.dart';

import '../ui/app_theme.dart';

class VoyageTimerBar extends StatelessWidget {
  const VoyageTimerBar({
    super.key,
    required this.progress,
  });

  final double progress;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xB8F3E6C8),
      child: SizedBox(
        height: 60,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const boatWidth = 78.0;
            final travel = (constraints.maxWidth - boatWidth - 20).clamp(0.0, double.infinity);
            final left = 10 + travel * progress.clamp(0.0, 1.0);
            return Stack(
              children: [
                Positioned(
                  left: left,
                  top: 8,
                  child: const CustomPaint(
                    size: Size(78, 44),
                    painter: TimerBoatPainter(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class TimerBoatPainter extends CustomPainter {
  const TimerBoatPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final hull = Path()
      ..moveTo(size.width * 0.09, size.height * 0.67)
      ..lineTo(size.width * 0.81, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.89)
      ..lineTo(size.width * 0.19, size.height * 0.89)
      ..close();
    canvas.drawPath(hull, Paint()..color = AppColors.navy);

    final mainSail = Path()
      ..moveTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.44, size.height * 0.22)
      ..lineTo(size.width * 0.69, size.height * 0.67)
      ..close();
    canvas.drawPath(mainSail, Paint()..color = AppColors.parchment);

    final jib = Path()
      ..moveTo(size.width * 0.41, size.height * 0.67)
      ..lineTo(size.width * 0.41, size.height * 0.28)
      ..lineTo(size.width * 0.22, size.height * 0.67)
      ..close();
    canvas.drawPath(jib, Paint()..color = AppColors.gold);

    final flag = Path()
      ..moveTo(size.width * 0.44, size.height * 0.22)
      ..lineTo(size.width * 0.56, size.height * 0.33)
      ..lineTo(size.width * 0.44, size.height * 0.31)
      ..close();
    canvas.drawPath(flag, Paint()..color = const Color(0xFFC45B4A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
