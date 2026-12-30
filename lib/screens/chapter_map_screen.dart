import 'package:flutter/material.dart';

import '../game/economy.dart';
import '../game/levels.dart';
import '../game/playtest.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/progress_store.dart';
import '../ui/app_theme.dart';
import '../widgets/game_chrome.dart';
import '../widgets/tide_chart.dart';
import 'game_screen.dart';

class ChapterMapScreen extends StatefulWidget {
  const ChapterMapScreen({super.key, required this.initialChapter});

  final int initialChapter;

  @override
  State<ChapterMapScreen> createState() => _ChapterMapScreenState();
}

class _ChapterMapScreenState extends State<ChapterMapScreen> {
  final _store = ProgressStore();
  late int _chapter;
  int _unlocked = 0;
  List<int> _stars = List<int>.filled(LevelCatalog.count, 0);
  LivesSnapshot _lives = const LivesSnapshot(lives: Economy.maxLives, nextLifeAt: null);
  bool _loading = true;
  int? _seenAvailableChapter;

  static const _spots = <Offset>[
    Offset(0.20, 0.86),
    Offset(0.14, 0.64),
    Offset(0.24, 0.40),
    Offset(0.50, 0.22),
    Offset(0.76, 0.40),
    Offset(0.86, 0.62),
    Offset(0.78, 0.84),
    Offset(0.56, 0.90),
    Offset(0.36, 0.78),
    Offset(0.42, 0.64),
  ];

  int get _availableChapter => _unlocked.clamp(0, LevelCatalog.count - 1) ~/ 10;
  int get _openThrough => Playtest.unlockAll ? LevelCatalog.count - 1 : _unlocked;
  int get _openChapter => _openThrough.clamp(0, LevelCatalog.count - 1) ~/ 10;
  int get _chapterStart => _chapter * 10;
  bool get _canPrev => _chapter > 0;
  bool get _canNext => _chapter < _openChapter;

  @override
  void initState() {
    super.initState();
    _chapter = widget.initialChapter.clamp(0, LevelCatalog.chapterCount - 1);
    _load();
  }

  Future<void> _load() async {
    final unlocked = await _store.unlockedLevel();
    final lives = await _store.lives();
    final stars = await _store.starCounts();
    if (!mounted) return;
    setState(() {
      final previousAvailable = _seenAvailableChapter;
      _unlocked = unlocked;
      _lives = lives;
      _stars = stars;
      _loading = false;
      if (previousAvailable == null || _availableChapter > previousAvailable) {
        _chapter = _availableChapter;
      } else {
        _chapter = _chapter.clamp(0, _openChapter);
      }
      _seenAvailableChapter = _availableChapter;
    });
  }

  Future<void> _openLevel(int index) async {
    if (index > _openThrough) return;
    final lives = await _store.lives();
    if (!mounted) return;
    if (lives.isEmpty) {
      setState(() => _lives = lives);
      _showNoLives();
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(levelIndex: index),
      ),
    );
    await _load();
  }

  Future<void> _watchForLife() async {
    final outcome = await AdService.instance.showRewarded();
    if (!mounted) return;
    if (outcome != RewardedOutcome.earned) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            outcome == RewardedOutcome.dismissed
                ? 'Watch the full ad to get a life.'
                : 'Ad is not ready yet. Try again in a moment.',
          ),
        ),
      );
      return;
    }
    AnalyticsService.instance.rewardAd(reward: 'life');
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

  void _showChapters() {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Chapters',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      pageBuilder: (context, _, _) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Material(
              color: Colors.transparent,
              child: GamePanel(
                ribbon: 'Chapters',
                child: SizedBox(
                  height: 360,
                  child: ListView.builder(
                    itemCount: LevelCatalog.chapterCount,
                    itemBuilder: (context, chapter) {
                      final start = chapter * 10;
                      final unlocked = start <= _openThrough;
                      return ListTile(
                        enabled: unlocked,
                        leading: Icon(
                          unlocked ? Icons.flag_rounded : Icons.lock_outline,
                          color: unlocked ? AppColors.navy : AppColors.muted,
                        ),
                        title: Text(
                          LevelCatalog.chapterName(start),
                          style: chartCaption(
                            size: 14,
                            color: unlocked ? AppColors.navy : AppColors.muted,
                          ),
                        ),
                        subtitle: Text(
                          unlocked ? 'Chapter ${chapter + 1}' : 'Locked',
                          style: chartCaption(size: 12, color: AppColors.muted),
                        ),
                        onTap: unlocked
                            ? () {
                                Navigator.of(context).pop();
                                setState(() => _chapter = chapter);
                              }
                            : null,
                      );
                    },
                  ),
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
    final title = LevelCatalog.chapterName(_chapterStart).toUpperCase();
    final currentIndex = _unlocked.clamp(0, LevelCatalog.count - 1);
    return ChartScaffold(
      wash: OceanWash.map,
      child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.navy))
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ChartNavButton(
                          label: 'HOME',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: gameTitle(size: 40).copyWith(
                          shadows: const [Shadow(color: Color(0xCCF3E6C8), offset: Offset(0, 1))],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      ChapterWaveLabel(text: 'CHAPTER ${_chapter + 1}'),
                      if (Playtest.unlockAll)
                        Text('TEST', style: chartCaption(size: 12, color: AppColors.navy)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ChartNavButton(
                            label: 'PREV',
                            leading: Icons.arrow_back_rounded,
                            enabled: _canPrev,
                            onTap: _canPrev ? () => setState(() => _chapter -= 1) : null,
                          ),
                          const Spacer(),
                          ChartNavButton(
                            label: 'CHAPTERS',
                            filled: true,
                            onTap: _showChapters,
                          ),
                          const Spacer(),
                          ChartNavButton(
                            label: 'NEXT',
                            trailing: Icons.arrow_forward_rounded,
                            filled: _canNext,
                            enabled: _canNext,
                            onTap: _canNext ? () => setState(() => _chapter += 1) : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final reached = (_unlocked - _chapterStart).clamp(0, 9);
                            return Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: VoyagePathPainter(spots: _spots, reached: reached),
                                  ),
                                ),
                                for (var i = 0; i < 10; i++)
                                  Positioned(
                                    left: _spots[i].dx * constraints.maxWidth - 43,
                                    top: _spots[i].dy * constraints.maxHeight - 36,
                                    child: IslandMark(
                                      label: '${_chapterStart + i + 1}',
                                      locked: _chapterStart + i > _openThrough,
                                      current: _chapterStart + i == currentIndex,
                                      cleared: _chapterStart + i < _unlocked ||
                                          (_stars[_chapterStart + i] > 0),
                                      stars: _stars[_chapterStart + i],
                                      onTap: () => _openLevel(_chapterStart + i),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      Text(
                        '✦   EXPLORE     SOLVE     SAIL   ✦',
                        style: chartCaption(size: 14, color: AppColors.navy),
                      ),
                    ],
                  ),
                ),
              ),
    );
  }
}
