import 'package:flutter/material.dart';

import '../ui/app_theme.dart';

class GameBackdrop extends StatelessWidget {
  const GameBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8EEDC), AppColors.bg, AppColors.bgDeep],
        ),
      ),
      child: child,
    );
  }
}

class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.play,
    this.shadow = AppColors.playDark,
    this.foreground = Colors.white,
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
        transform: Matrix4.translationValues(0, _down ? 4 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: widget.shadow,
              offset: Offset(0, _down ? 1 : 5),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: widget.foreground),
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
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFF0E0C8), width: 3),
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
              color: ribbonColor ?? AppColors.gold,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: (ribbonColor ?? AppColors.goldDark).withValues(alpha: 0.9),
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ribbon!,
                  style: gameTitle(size: 22, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
