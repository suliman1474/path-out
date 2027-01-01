import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../game/economy.dart';
import '../game/levels.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/progress_store.dart';
import '../ui/app_theme.dart';
import '../widgets/game_chrome.dart';
import '../widgets/tide_chart.dart';
import 'chapter_map_screen.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _store = ProgressStore();
  Timer? _ticker;
  int _unlocked = 0;
  LivesSnapshot _lives = const LivesSnapshot(lives: Economy.maxLives, nextLifeAt: null);
  DailySnapshot _daily = const DailySnapshot(dayKey: '', cleared: false, streak: 0);
  String _versionLabel = '';
  bool _loading = true;

  int get _currentIndex => _unlocked.clamp(0, LevelCatalog.count - 1);
  int get _currentChapter => _currentIndex ~/ 10;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _refreshLives());
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final unlocked = await _store.unlockedLevel();
    final lives = await _store.lives();
    final daily = await _store.daily();
    final versionLabel = await _readVersionLabel();
    if (!mounted) return;
    setState(() {
      _unlocked = unlocked;
      _lives = lives;
      _daily = daily;
      _versionLabel = versionLabel;
      _loading = false;
    });
  }

  Future<String> _readVersionLabel() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final version = info.version.trim();
      final code = info.buildNumber.trim();
      if (version.isEmpty || code.isEmpty) return '';
      return '$version($code)';
    } catch (_) {
      return '';
    }
  }

  Future<void> _refreshLives() async {
    if (_loading) return;
    final lives = await _store.lives();
    if (!mounted) return;
    if (lives.lives != _lives.lives || lives.nextLifeAt != _lives.nextLifeAt) {
      setState(() => _lives = lives);
    } else if (!_lives.isFull) {
      setState(() {});
    }
  }

  Future<void> _openChart() async {
    await _load();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChapterMapScreen(initialChapter: _currentChapter),
      ),
    );
    await _load();
  }

  Future<void> _openDaily() async {
    final lives = await _store.lives();
    if (!mounted) return;
    if (lives.isEmpty) {
      setState(() => _lives = lives);
      _showNoLives();
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const GameScreen(levelIndex: 0, daily: true),
      ),
    );
    await _load();
  }

  Future<void> _watchForLife() async {
    final outcome = await AdService.instance.showRewarded();
    if (!mounted) return;
    if (outcome != RewardedOutcome.earned) {
      final lives = await _store.lives();
      if (!mounted) return;
      setState(() => _lives = lives);
      if (lives.isEmpty) _showNoLives();
      return;
    }
    unawaited(AnalyticsService.instance.rewardAd(reward: 'life'));
    final lives = await _store.grantLife();
    if (!mounted) return;
    setState(() => _lives = lives);
  }

  void _showNoLives() {
    final wait = _lives.timeUntilNext(DateTime.now());
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'No lives',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      pageBuilder: (context, _, _) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Material(
              color: Colors.transparent,
              child: GamePanel(
                ribbon: 'No lives left',
                ribbonColor: AppColors.coral,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      wait == null
                          ? 'Watch an ad for a life, or wait for the next one.'
                          : 'Next life in ${Economy.formatWait(wait)}.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35),
                    ),
                    const SizedBox(height: 16),
                    GameButton(
                      label: 'Watch ad',
                      icon: Icons.favorite_rounded,
                      color: AppColors.coral,
                      shadow: const Color(0xFFB43C30),
                      onTap: () async {
                        Navigator.of(context).pop();
                        await _watchForLife();
                      },
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Wait', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPrivacy() {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Privacy',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      pageBuilder: (context, _, _) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Material(
              color: Colors.transparent,
              child: GamePanel(
                ribbon: 'Privacy',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Path Out stores level progress, lives, hints, and stars on this phone. Optional reminders stay on this phone. Google Analytics records how levels are played. Firebase Remote Config checks whether this app version can keep playing. Ads are shown by Google and may use device advertising signals. No account is required.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700, height: 1.35),
                    ),
                    const SizedBox(height: 12),
                    const SelectableText(
                      'https://suliman1474.github.io/path-out/privacy-policy.html',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.tealDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GameButton(
                      label: 'Close',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final startLabel = _unlocked == 0 ? 'START VOYAGE' : 'CONTINUE';
    return ChartScaffold(
      child: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.navy))
          : LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 700;
                final titleSize = (constraints.maxWidth * 0.22)
                    .clamp(52.0, compact ? 68.0 : 86.0);
                final titleStyle = gameTitle(size: titleSize, color: AppColors.navy).copyWith(
                  height: 0.86,
                  shadows: const [
                    Shadow(color: Color(0xB3F3E6C8), offset: Offset(0, 1)),
                  ],
                );
                return Column(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
                        child: Row(
                          children: [
                            CompassRose(size: compact ? 32 : 40),
                            const Spacer(),
                            LifeHearts(lives: _lives.lives, refill: _lives, size: compact ? 18 : 22),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 36 : 72),
                    Text('PATH', style: titleStyle, textAlign: TextAlign.center),
                    Text('OUT', style: titleStyle, textAlign: TextAlign.center),
                    SizedBox(height: compact ? 8 : 12),
                    Text(
                      'Chart your course.',
                      style: chartCaption(size: compact ? 16 : 20, color: AppColors.navy),
                    ),
                    SizedBox(height: compact ? 18 : 28),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: compact ? 36 : 42),
                      child: ChartButton(
                        label: startLabel,
                        onTap: _openChart,
                      ),
                    ),
                    SizedBox(height: compact ? 10 : 14),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: compact ? 36 : 42),
                      child: ChartButton(
                        label: _daily.cleared ? 'REPLAY DAILY TIDE' : 'DAILY TIDE',
                        primary: false,
                        onTap: _openDaily,
                      ),
                    ),
                    TextButton(
                      onPressed: _showPrivacy,
                      child: Text('Privacy', style: chartCaption(size: 12, color: AppColors.navy)),
                    ),
                    if (_versionLabel.isNotEmpty)
                      Text(
                        _versionLabel,
                        style: chartCaption(size: 12, color: AppColors.navy),
                      ),
                    const Spacer(),
                  ],
                );
              },
            ),
    );
  }
}
