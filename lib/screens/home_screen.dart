import 'dart:async';

import 'package:flutter/material.dart';

import '../game/economy.dart';
import '../game/levels.dart';
import '../services/ad_service.dart';
import '../services/progress_store.dart';
import '../ui/app_theme.dart';
import '../widgets/game_chrome.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final _store = ProgressStore();
  final _currentLevelKey = GlobalKey();
  PageController? _pages;
  late final AnimationController _float;
  Timer? _ticker;
  int _unlocked = 0;
  int _hints = Economy.dailyFreeHints;
  LivesSnapshot _lives = const LivesSnapshot(lives: Economy.maxLives, nextLifeAt: null);
  DailySnapshot _daily = const DailySnapshot(dayKey: '', cleared: false, streak: 0);
  List<int> _stars = List<int>.filled(LevelCatalog.count, 0);
  bool _loading = true;

  int get _currentIndex => _unlocked.clamp(0, LevelCatalog.count - 1);

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _refreshLives());
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _float.dispose();
    _pages?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final unlocked = await _store.unlockedLevel();
    final hints = await _store.hintsLeft();
    final lives = await _store.lives();
    final daily = await _store.daily();
    final stars = await _store.starCounts();
    if (!mounted) return;
    final chapter = unlocked.clamp(0, LevelCatalog.count - 1) ~/ 10;
    _pages ??= PageController(initialPage: chapter, viewportFraction: 0.82);
    setState(() {
      _unlocked = unlocked;
      _hints = hints;
      _lives = lives;
      _daily = daily;
      _stars = stars;
      _loading = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrentChapter());
  }

  void _showCurrentChapter() {
    final chapter = _currentIndex ~/ 10;
    final pages = _pages;
    if (pages == null || !pages.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCurrentChapter();
      });
      return;
    }
    final current = pages.page?.round() ?? pages.initialPage;
    if (current == chapter) return;
    pages.animateToPage(
      chapter,
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeOutCubic,
    );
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

  Future<void> _open(int index, {bool daily = false}) async {
    final lives = await _store.lives();
    if (!mounted) return;
    if (lives.isEmpty) {
      setState(() => _lives = lives);
      _showNoLives();
      return;
    }
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => GameScreen(levelIndex: index, daily: daily),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            ),
          );
        },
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
                      'Path Out stores level progress, lives, hints, and stars on this phone. Optional reminders stay on this phone. Ads are shown by Google and may use device advertising signals. No account is required.',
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

  String get _reminder {
    if (!_lives.isFull) {
      final wait = _lives.timeUntilNext(DateTime.now());
      if (_lives.isEmpty) {
        return wait == null ? 'No lives left' : 'Next life in ${Economy.formatWait(wait)}';
      }
      return wait == null ? 'Lives refilling' : 'Next life in ${Economy.formatWait(wait)}';
    }
    if (!_daily.cleared) return 'Daily board is waiting';
    return 'Lives are full';
  }

  int get _totalStars => _stars.fold(0, (sum, value) => sum + value);

  @override
  Widget build(BuildContext context) {
    final cleared = _unlocked.clamp(0, LevelCatalog.count);
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 380;
    return Scaffold(
      body: GameBackdrop(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(compact ? 12 : 20, 34, compact ? 12 : 20, 0),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: AnimatedBuilder(
                                  animation: _float,
                                  builder: (context, child) {
                                    return Transform.translate(
                                      offset: Offset(0, -3 + _float.value * 6),
                                      child: child,
                                    );
                                  },
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text('Path Out', style: gameTitle(size: compact ? 32 : 38)),
                                  ),
                                ),
                              ),
                              _LifeBank(lives: _lives),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _reminder,
                                  style: const TextStyle(
                                    color: AppColors.tealDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _showPrivacy,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Privacy',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _StatChip(icon: Icons.flag_rounded, label: '$cleared / ${LevelCatalog.count}'),
                              SizedBox(width: compact ? 6 : 8),
                              _StatChip(icon: Icons.star_rounded, label: '$_totalStars'),
                              SizedBox(width: compact ? 6 : 8),
                              _StatChip(icon: Icons.lightbulb_rounded, label: '$_hints'),
                              SizedBox(width: compact ? 6 : 8),
                              _StatChip(icon: Icons.local_fire_department_rounded, label: '${_daily.streak}'),
                            ],
                          ),
                          const SizedBox(height: 18),
                          GameButton(
                            label: _unlocked == 0 ? 'Start level 1' : 'Continue level ${_unlocked + 1}',
                            icon: Icons.play_arrow_rounded,
                            onTap: () => _open(_currentIndex),
                          ),
                          const SizedBox(height: 12),
                          _DailyCard(
                            daily: _daily,
                            onPlay: () => _open(0, daily: true),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pages,
                        padEnds: true,
                        physics: const PageScrollPhysics(parent: BouncingScrollPhysics()),
                        itemCount: LevelCatalog.chapterCount,
                        itemBuilder: (context, chapter) {
                          return AnimatedBuilder(
                            animation: _pages!,
                            builder: (context, child) {
                              var delta = 0.0;
                              if (_pages!.hasClients && _pages!.position.haveDimensions) {
                                final page = _pages!.page ?? _pages!.initialPage.toDouble();
                                delta = (page - chapter).abs();
                              }
                              final scale = (1 - delta * 0.14).clamp(0.84, 1.0);
                              final opacity = (1 - delta * 0.38).clamp(0.45, 1.0);
                              return Opacity(
                                opacity: opacity,
                                child: Transform.translate(
                                  offset: Offset(0, delta * 14),
                                  child: Transform.scale(
                                    scale: scale,
                                    child: child,
                                  ),
                                ),
                              );
                            },
                            child: Align(
                              alignment: const Alignment(0, -0.48),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: _ChapterIsland(
                                  chapter: chapter,
                                  unlocked: _unlocked,
                                  currentIndex: _currentIndex,
                                  stars: _stars,
                                  pulse: _float,
                                  currentKey: _currentLevelKey,
                                  onOpen: _open,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ChapterIsland extends StatelessWidget {
  const _ChapterIsland({
    required this.chapter,
    required this.unlocked,
    required this.currentIndex,
    required this.stars,
    required this.pulse,
    required this.currentKey,
    required this.onOpen,
  });

  final int chapter;
  final int unlocked;
  final int currentIndex;
  final List<int> stars;
  final Animation<double> pulse;
  final GlobalKey currentKey;
  final Future<void> Function(int index, {bool daily}) onOpen;

  static const _tints = [
    Color(0xFF1AA39A),
    Color(0xFFE0A21A),
    Color(0xFFE25B4A),
    Color(0xFF3D8BDB),
    Color(0xFF8B6AD9),
    Color(0xFF2FBF71),
    Color(0xFFD46A3A),
    Color(0xFF1C6E8C),
  ];

  @override
  Widget build(BuildContext context) {
    final start = chapter * 10;
    final tint = _tints[chapter % _tints.length];
    final chapterStars = [
      for (var i = start; i < start + 10 && i < stars.length; i++) stars[i],
    ].fold(0, (sum, value) => sum + value);
    final lockedChapter = start > unlocked;

    return Container(
        padding: EdgeInsets.fromLTRB(
          MediaQuery.sizeOf(context).width < 380 ? 10 : 14,
          12,
          MediaQuery.sizeOf(context).width < 380 ? 10 : 14,
          12,
        ),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: tint.withValues(alpha: 0.28), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 6)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      '${chapter + 1}',
                      style: gameTitle(size: 18, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LevelCatalog.chapterName(start),
                        style: gameTitle(size: 22),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        lockedChapter ? 'Locked' : '$chapterStars / 30 stars',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _SnakeRow(
              indices: [for (var i = 0; i < 5; i++) start + i],
              unlocked: unlocked,
              currentIndex: currentIndex,
              stars: stars,
              tint: tint,
              pulse: pulse,
              currentKey: currentKey,
              onOpen: onOpen,
            ),
            const SizedBox(height: 10),
            _SnakeRow(
              indices: [for (var i = 5; i < 10; i++) start + i],
              unlocked: unlocked,
              currentIndex: currentIndex,
              stars: stars,
              tint: tint,
              pulse: pulse,
              currentKey: currentKey,
              onOpen: onOpen,
            ),
          ],
        ),
    );
  }
}

class _SnakeRow extends StatelessWidget {
  const _SnakeRow({
    required this.indices,
    required this.unlocked,
    required this.currentIndex,
    required this.stars,
    required this.tint,
    required this.pulse,
    required this.currentKey,
    required this.onOpen,
  });

  final List<int> indices;
  final int unlocked;
  final int currentIndex;
  final List<int> stars;
  final Color tint;
  final Animation<double> pulse;
  final GlobalKey currentKey;
  final Future<void> Function(int index, {bool daily}) onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final nodeSize = ((constraints.maxWidth - 32) / 5).clamp(34.0, 44.0);
        return Row(
          children: [
            for (var i = 0; i < indices.length; i++) ...[
              if (i > 0)
                SizedBox(
                  width: 8,
                  child: Container(
                    height: 6,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: indices[i] <= unlocked || indices[i - 1] <= unlocked
                          ? tint.withValues(alpha: 0.45)
                          : AppColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              Expanded(
                child: _LevelNode(
                  key: indices[i] == currentIndex ? currentKey : null,
                  index: indices[i],
                  unlocked: unlocked,
                  current: indices[i] == currentIndex,
                  stars: indices[i] < stars.length ? stars[indices[i]] : 0,
                  tint: tint,
                  pulse: pulse,
                  size: nodeSize,
                  onOpen: onOpen,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    super.key,
    required this.index,
    required this.unlocked,
    required this.current,
    required this.stars,
    required this.tint,
    required this.pulse,
    required this.size,
    required this.onOpen,
  });

  final int index;
  final int unlocked;
  final bool current;
  final int stars;
  final Color tint;
  final Animation<double> pulse;
  final double size;
  final Future<void> Function(int index, {bool daily}) onOpen;

  @override
  Widget build(BuildContext context) {
    final locked = index > unlocked;
    final cleared = index < unlocked || stars > 0;
    return GestureDetector(
      onTap: locked ? null : () => onOpen(index),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (context, child) {
              final scale = current ? 1 + pulse.value * 0.04 : 1.0;
              return Transform.scale(scale: scale, child: child);
            },
            child: SizedBox(
              width: size,
              height: size,
              child: Padding(
                padding: EdgeInsets.all(current ? 0 : 2),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: locked
                        ? const Color(0xFFE4D3B8)
                        : current
                            ? AppColors.gold
                            : cleared
                                ? tint
                                : AppColors.card,
                    border: Border.all(
                      color: locked
                          ? const Color(0xFFCDB892)
                          : current
                              ? AppColors.goldDark
                              : tint.withValues(alpha: 0.8),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: current ? AppColors.goldDark : const Color(0x33000000),
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: locked
                        ? const Icon(Icons.lock_rounded, color: AppColors.muted, size: 16)
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                '${index + 1}',
                                style: gameTitle(
                                  size: current ? 18 : 16,
                                  color: current || cleared ? Colors.white : AppColors.ink,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (star) {
                final lit = !locked && star < stars;
                return Icon(
                  Icons.star_rounded,
                  size: 11,
                  color: lit ? AppColors.goldDark : AppColors.line,
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.daily, required this.onPlay});

  final DailySnapshot daily;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    final subtitle = daily.cleared
        ? (daily.streak > 0 ? 'Cleared today  ·  streak ${daily.streak}' : 'Cleared today')
        : (daily.streak > 0 ? 'Streak ${daily.streak}  ·  waiting today' : 'A new board every day');
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(compact ? 10 : 12, 10, compact ? 10 : 12, 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0E0C8), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFD9C4A4), offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: daily.cleared ? AppColors.teal : AppColors.gold,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  daily.cleared ? Icons.check_rounded : Icons.wb_sunny_rounded,
                  color: daily.cleared ? Colors.white : AppColors.ink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily board', style: gameTitle(size: 20)),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GameButton(
            label: daily.cleared ? 'Replay daily board' : 'Play daily board',
            icon: Icons.wb_sunny_rounded,
            color: daily.cleared ? AppColors.teal : AppColors.gold,
            shadow: daily.cleared ? AppColors.tealDark : AppColors.goldDark,
            foreground: daily.cleared ? Colors.white : AppColors.ink,
            onTap: onPlay,
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0xFFD9C4A4), offset: Offset(0, 2)),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.tealDark),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FillingHeart extends StatelessWidget {
  const _FillingHeart({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.favorite_border_rounded, color: AppColors.line, size: 22),
          ClipRect(
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: progress.clamp(0.08, 1.0),
              child: const Icon(Icons.favorite_rounded, color: AppColors.heart, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _LifeBank extends StatelessWidget {
  const _LifeBank({required this.lives});

  final LivesSnapshot lives;

  @override
  Widget build(BuildContext context) {
    final wait = lives.timeUntilNext(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          children: List.generate(Economy.maxLives, (index) {
            final alive = index < lives.lives;
            final filling = !alive && index == lives.lives && wait != null;
            return Padding(
              padding: const EdgeInsets.only(left: 2),
              child: filling
                  ? _FillingHeart(progress: lives.refillProgress(DateTime.now()))
                  : Icon(
                      alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: alive ? AppColors.heart : AppColors.line,
                      size: 22,
                    ),
            );
          }),
        ),
        if (wait != null)
          Text(
            Economy.formatWait(wait),
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}
