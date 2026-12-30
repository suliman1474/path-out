import 'package:flutter/material.dart';

import '../services/update_service.dart';
import '../ui/app_theme.dart';
import '../widgets/tide_chart.dart';

class UpdateRequiredScreen extends StatefulWidget {
  const UpdateRequiredScreen({super.key});

  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen> {
  bool _opening = false;

  Future<void> _update() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await UpdateService.instance.startUpdate();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChartScaffold(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
          child: Column(
            children: [
              const Spacer(),
              Text(
                'PATH OUT',
                style: gameTitle(size: 42, color: AppColors.navy).copyWith(
                  shadows: const [
                    Shadow(color: Color(0xB3F3E6C8), offset: Offset(0, 1)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Update required',
                style: gameTitle(size: 28, color: AppColors.navy),
              ),
              const SizedBox(height: 12),
              Text(
                'A new Path Out voyage is ready. Update the app to keep playing.',
                textAlign: TextAlign.center,
                style: chartCaption(size: 16, color: AppColors.navy),
              ),
              const SizedBox(height: 28),
              ChartButton(
                label: _opening ? 'OPENING PLAY' : 'UPDATE',
                onTap: _update,
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
