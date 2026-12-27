import 'package:flutter/material.dart';

import '../ui/app_theme.dart';
import 'tide_chart.dart';

class GameBackdrop extends StatelessWidget {
  const GameBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const ChartPaperPainter(),
      child: child,
    );
  }
}

class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.navy,
    this.shadow = AppColors.navyDeep,
    this.foreground = AppColors.parchment,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color shadow;
  final Color foreground;
  final IconData? icon;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: widget.shadow,
              offset: Offset(0, _down ? 1 : 4),
            ),
          ],
        ),
        child: CustomPaint(
          foregroundPainter: const RopeBorderPainter(radius: 26),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(28),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      color: widget.color == AppColors.parchment ? AppColors.goldDark : AppColors.gold,
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    widget.label,
                    style: gameTitle(size: 22, color: widget.foreground),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GamePanel extends StatelessWidget {
  const GamePanel({super.key, required this.child, this.ribbon, this.ribbonColor});

  final Widget child;
  final String? ribbon;
  final Color? ribbonColor;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          margin: EdgeInsets.only(top: ribbon == null ? 0 : 18),
          padding: EdgeInsets.fromLTRB(22, ribbon == null ? 22 : 34, 22, 22),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.navy, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 18,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
        if (ribbon != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
            decoration: BoxDecoration(
              color: ribbonColor ?? AppColors.navy,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.rope, width: 1.6),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ribbon!,
                  style: gameTitle(size: 20, color: AppColors.parchment),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
