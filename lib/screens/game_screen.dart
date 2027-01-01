import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/economy.dart';
import '../game/levels.dart';
import '../game/models.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/notification_service.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../ui/app_theme.dart';
import '../widgets/game_chrome.dart';
import '../widgets/puzzle_board.dart';
import '../widgets/tide_chart.dart';
import '../widgets/tide_help_demo.dart';
import '../widgets/voyage_timer.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.levelIndex,
    this.daily = false,
  });

  final int levelIndex;
  final bool daily;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _store = ProgressStore();
  final _boardKey = GlobalKey<PuzzleBoardState>();

  late int _levelIndex;
  late BoardState _board;
  int _hints = Economy.dailyFreeHints;
  int _lives = Economy.maxLives;
  int _mistakes = 0;
  int? _hintId;
  final Set<int> _exitingIds = {};
  bool _busy = false;
  bool _won = false;
  bool _finishingWin = false;
  bool _lost = false;
  bool _showHelp = false;
  bool _noLives = false;
  bool _ready = false;
  bool _watchingAd = false;
  bool _timedOut = false;
  bool _stuck = false;
  bool _turning = false;
  bool _showTideHelp = false;
  int _dailyStreak = 0;
  int _savedElapsedMs = 0;
  LivesSnapshot _lifeClock = const LivesSnapshot(lives: Economy.maxLives, nextLifeAt: null);
  Timer? _lifeTicker;
  AnimationController? _voyageTimer;

  int get _starsEarned => Economy.starsForHearts((3 - _mistakes).clamp(1, 3));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _levelIndex = widget.levelIndex;
    _boot();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lifeTicker?.cancel();
    _voyageTimer?.dispose();
    _voyageTimer = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      unawaited(_saveProgress());
    }
  }

  Level _level() {
    if (widget.daily) return LevelCatalog.daily(DateTime.now());
    return LevelCatalog.byIndex(_levelIndex);
  }

  Future<void> _boot() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final hints = await _store.hintsLeft();
    final seen = await _store.seenHelp();
    final seenTide = await _store.seenTideHelp();
    final lives = await _store.lives();
    final daily = widget.daily ? await _store.daily() : null;
    final board = await _restoredBoard();
    if (!mounted) return;
    final limitMs = _voyageLimit(board.state.level).inMilliseconds;
    final elapsedMs = board.elapsedMs.clamp(0, limitMs);
    final timedOut = elapsedMs >= limitMs && limitMs > 0;
    setState(() {
      _board = board.state;
      _mistakes = board.mistakes;
      _savedElapsedMs = elapsedMs;
      _hints = hints;
      _lives = lives.lives;
      _lifeClock = lives;
      _dailyStreak = daily?.streak ?? 0;
      _noLives = lives.isEmpty;
      _lost = timedOut && lives.isEmpty;
      _showHelp = !seen && !widget.daily && _levelIndex == 0;
      _showTideHelp = !_showHelp && !seenTide && board.state.level.hasTides;
      _timedOut = timedOut;
      _stuck = board.state.stuck;
      _turning = board.state.stuck && board.state.turnsLeft > 0;
      _ready = true;
    });
    _resetVoyageTimer(elapsedMs: _savedElapsedMs);
    _syncLifeTicker();
    _syncVoyageTimer();
    unawaited(_logLevelStart());
  }

  Future<void> _logLevelStart() {
    return AnalyticsService.instance.levelStart(
      level: _levelIndex + 1,
      daily: widget.daily,
      tides: _board.level.hasTides,
    );
  }

  Duration _voyageLimit(Level level) {
    var seconds = 12 + 3.5 * level.arrows.length;
    if (level.isShaped) seconds += 8;
    if (!widget.daily && _levelIndex < 3) {
      if (seconds < 70) seconds = 70;
    } else if (!widget.daily && _levelIndex < 10) {
      if (seconds < 55) seconds = 55;
    }
    return Duration(milliseconds: (seconds * 1000).round());
  }

  int _voyageElapsedMs() {
    final timer = _voyageTimer;
    final duration = timer?.duration;
    if (timer == null || duration == null) return _savedElapsedMs;
    return (duration.inMilliseconds * timer.value).round();
  }

  void _resetVoyageTimer({int elapsedMs = 0}) {
    _voyageTimer?.dispose();
    _voyageTimer = null;
    final duration = _voyageLimit(_level());
    final limitMs = duration.inMilliseconds;
    final clamped = elapsedMs.clamp(0, limitMs);
    _savedElapsedMs = clamped;
    _voyageTimer = AnimationController(
      vsync: this,
      duration: duration,
      value: limitMs == 0 ? 0 : clamped / limitMs,
    )
      ..addListener(() {
        if (mounted) setState(() {});
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _onTimeout();
        }
      });
  }

  void _syncVoyageTimer() {
    final timer = _voyageTimer;
    if (timer == null) return;
    final blocked = !_ready ||
        _showHelp ||
        _showTideHelp ||
        _won ||
        _lost ||
        _noLives ||
        _timedOut ||
        _stuck ||
        _turning ||
        _finishingWin ||
        _watchingAd;
    if (blocked) {
      timer.stop();
      return;
    }
    if (!timer.isAnimating && timer.value < 1) {
      timer.forward();
    }
  }

  Future<void> _onTimeout() async {
    if (_won || _lost || _timedOut || _finishingWin || _stuck || _turning || !mounted) return;
    SoundService.instance.fail();
    final lives = await _store.spendLife();
    if (!mounted) return;
    setState(() {
      _timedOut = true;
      _lives = lives.lives;
      _lifeClock = lives;
      _noLives = lives.isEmpty;
      if (lives.isEmpty) _lost = true;
    });
    unawaited(
      AnalyticsService.instance.levelFail(
        level: _levelIndex + 1,
        daily: widget.daily,
        reason: 'timeout',
      ),
    );
    _syncLifeTicker();
    _syncVoyageTimer();
    await _saveProgress();
  }

  void _syncLifeTicker() {
    _lifeTicker?.cancel();
    if (_lifeClock.isFull) return;
    _lifeTicker = Timer.periodic(const Duration(seconds: 1), (_) async {
      final lives = await _store.lives();
      if (!mounted) return;
      setState(() {
        _lifeClock = lives;
        _lives = lives.lives;
        if (!lives.isEmpty) {
          _noLives = false;
        }
      });
      if (lives.isFull) _lifeTicker?.cancel();
    });
  }

  Future<({BoardState state, int mistakes, int elapsedMs})> _restoredBoard() async {
    final level = _level();
    final saved = widget.daily
        ? await _store.dailyBoardProgress()
        : await _store.boardProgress(_levelIndex);
    if (saved == null) {
      return (state: BoardState(level), mistakes: 0, elapsedMs: 0);
    }
    final restored = BoardState(
      level,
      remainingIds: saved.remaining,
      sandbars: saved.sandbars,
      turnedIds: saved.turned,
      turnsLeft: saved.turnsLeft,
      adTurnUsed: saved.adTurnUsed,
    );
    if (restored.remaining.isEmpty || (restored.fresh && saved.mistakes == 0)) {
      return (state: BoardState(level), mistakes: 0, elapsedMs: 0);
    }
    return (state: restored, mistakes: saved.mistakes, elapsedMs: saved.elapsedMs);
  }

  Future<void> _saveProgress() async {
    if (!_ready || _won || _finishingWin) return;
    final remaining = _board.remaining.toList();
    if (remaining.isEmpty) return;
    if (_board.fresh && _mistakes == 0) {
      await _clearProgress();
      return;
    }
    final progress = BoardProgress(
      remaining: remaining,
      mistakes: _mistakes,
      sandbars: _board.sandbars.toList(),
      turned: [
        for (final arrow in _board.liveArrows)
          if (arrow.turned) arrow.id,
      ],
      turnsLeft: _board.turnsLeft,
      adTurnUsed: _board.adTurnUsed,
      elapsedMs: _timedOut
          ? _voyageLimit(_board.level).inMilliseconds
          : _voyageElapsedMs(),
    );
    if (widget.daily) {
      await _store.saveDailyBoardProgress(progress);
    } else {
      await _store.saveBoardProgress(_levelIndex, progress);
    }
  }

  Future<void> _clearProgress() async {
    if (widget.daily) {
      await _store.clearDailyBoardProgress();
    } else {
      await _store.clearBoardProgress(_levelIndex);
    }
  }

  Future<void> _tap(int id) async {
    if (_busy || _won || _lost || _showHelp || _showTideHelp || _noLives || _finishingWin || _timedOut) {
      return;
    }
    if (_turning) {
      final fromAd = _board.adTurnUsed;
      if (!_board.reverse(id)) return;
      HapticFeedback.selectionClick();
      unawaited(
        AnalyticsService.instance.turnUsed(
          level: _levelIndex + 1,
          daily: widget.daily,
          fromAd: fromAd,
        ),
      );
      setState(() {
        _turning = false;
        _stuck = _board.stuck;
        _hintId = null;
      });
      _syncVoyageTimer();
      unawaited(_saveProgress());
      return;
    }
    if (_stuck) return;
    final arrow = _board.arrowById(id);
    if (!_board.remaining.contains(id) || _exitingIds.contains(id)) return;
    if (_board.canExit(arrow)) {
      HapticFeedback.selectionClick();
      SoundService.instance.exit();
      _board.release(id);
      _exitingIds.add(id);
      _hintId = null;
      setState(() {});
      unawaited(_saveProgress());
      unawaited(_finishExit(id));
      return;
    }
    setState(() => _busy = true);
    SoundService.instance.block();
    await _boardKey.currentState?.playBlocked(id);
    final lives = await _store.spendLife();
    _mistakes += 1;
    _lives = lives.lives;
    _lifeClock = lives;
    _noLives = lives.isEmpty;
    if (_lives <= 0) {
      _lost = true;
      SoundService.instance.fail();
      unawaited(
        AnalyticsService.instance.levelFail(
          level: _levelIndex + 1,
          daily: widget.daily,
          reason: 'lives',
        ),
      );
    }
    _syncLifeTicker();
    _syncVoyageTimer();
    await _saveProgress();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _finishExit(int id) async {
    await _boardKey.currentState?.playExit(id);
    if (!mounted) return;
    setState(() {
      _exitingIds.remove(id);
      if (!_board.cleared && _exitingIds.isEmpty && _board.stuck) {
        _stuck = true;
        _turning = _board.turnsLeft > 0;
        unawaited(
          AnalyticsService.instance.tideStuck(
            level: _levelIndex + 1,
            daily: widget.daily,
            turnsLeft: _board.turnsLeft,
            adTurnUsed: _board.adTurnUsed,
          ),
        );
      }
    });
    _syncVoyageTimer();
    if (_board.cleared && _exitingIds.isEmpty) {
      await _finishWin();
    }
  }

  Future<void> _finishWin() async {
    if (_finishingWin || _won) return;
    _finishingWin = true;
    await _onWin();
    if (mounted) setState(() {});
  }

  Future<void> _onWin() async {
    SoundService.instance.win();
    if (widget.daily) {
      final daily = await _store.completeDaily();
      _dailyStreak = daily.streak;
    } else {
      await _store.unlockThrough(_levelIndex + 1);
      await _store.saveStars(_levelIndex, _starsEarned);
    }
    await _clearProgress();
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!widget.daily) {
      await AdService.instance.showInterstitialIfNeeded(_levelIndex);
    }
    _won = true;
    _syncVoyageTimer();
    unawaited(
      AnalyticsService.instance.levelWin(
        level: _levelIndex + 1,
        daily: widget.daily,
        mistakes: _mistakes,
        stars: _starsEarned,
      ),
    );
  }

  Future<void> _useHint() async {
    if (_won || _lost || _showHelp || _showTideHelp || _noLives || _watchingAd || _finishingWin || _timedOut || _stuck || _turning) {
      return;
    }
    final fromAd = _hints <= 0;
    if (fromAd) {
      final earned = await _watchRewardedAd();
      if (!earned) return;
      unawaited(AnalyticsService.instance.rewardAd(reward: 'hint'));
    } else {
      _hints = await _store.consumeHint();
    }
    final free = _board.firstFreeArrow();
    if (free == null) return;
    SoundService.instance.hint();
    unawaited(
      AnalyticsService.instance.hintUsed(
        level: _levelIndex + 1,
        daily: widget.daily,
        fromAd: fromAd,
      ),
    );
    setState(() => _hintId = free.id);
  }

  Future<bool> _watchRewardedAd() async {
    if (_watchingAd) return false;
    setState(() => _watchingAd = true);
    _syncVoyageTimer();
    final outcome = await AdService.instance.showRewarded();
    if (!mounted) return false;
    setState(() => _watchingAd = false);
    _syncVoyageTimer();
    return outcome == RewardedOutcome.earned;
  }

  Future<void> _watchForTurn() async {
    if (!_board.canOfferAdTurn || _watchingAd) return;
    final earned = await _watchRewardedAd();
    if (!earned || !mounted) return;
    if (!_board.grantAdTurn()) return;
    unawaited(AnalyticsService.instance.rewardAd(reward: 'turn'));
    setState(() {
      _stuck = true;
      _turning = true;
      _hintId = null;
    });
    _syncVoyageTimer();
    unawaited(_saveProgress());
  }

  Future<void> _watchForHeart() async {
    final earned = await _watchRewardedAd();
    if (!earned || !mounted) return;
    unawaited(AnalyticsService.instance.rewardAd(reward: 'life'));
    final lives = await _store.grantLife();
    if (!mounted) return;
    setState(() {
      _lives = lives.lives;
      _lifeClock = lives;
      _lost = false;
      _noLives = lives.isEmpty;
      if (!lives.isEmpty) _timedOut = false;
    });
    _syncLifeTicker();
    _syncVoyageTimer();
  }

  Future<void> _watchForLife() async {
    final earned = await _watchRewardedAd();
    if (!earned || !mounted) return;
    unawaited(AnalyticsService.instance.rewardAd(reward: 'life'));
    final lives = await _store.grantLife();
    if (!mounted) return;
    setState(() {
      _lives = lives.lives;
      _lifeClock = lives;
      _noLives = lives.isEmpty;
      _lost = lives.isEmpty;
      if (!lives.isEmpty) _timedOut = false;
    });
    _syncLifeTicker();
    _syncVoyageTimer();
  }

  Future<LivesSnapshot> _syncLives() async {
    final lives = await _store.lives();
    if (!mounted) return lives;
    setState(() {
      _lives = lives.lives;
      _lifeClock = lives;
      _noLives = lives.isEmpty;
    });
    _syncLifeTicker();
    return lives;
  }

  Future<void> _restart() async {
    if (_finishingWin) return;
    final lives = await _syncLives();
    if (!mounted) return;
    if (lives.isEmpty) {
      setState(() {
        _lost = true;
        _noLives = true;
      });
      _syncVoyageTimer();
      return;
    }
    unawaited(
      AnalyticsService.instance.levelRestart(
        level: _levelIndex + 1,
        daily: widget.daily,
      ),
    );
    _boardKey.currentState?.resetMotion();
    await _clearProgress();
    setState(() {
      _board = BoardState(_level());
      _mistakes = 0;
      _hintId = null;
      _exitingIds.clear();
      _won = false;
      _lost = false;
      _busy = false;
      _finishingWin = false;
      _timedOut = false;
      _stuck = false;
      _turning = false;
      _savedElapsedMs = 0;
    });
    _resetVoyageTimer();
    _syncVoyageTimer();
    unawaited(_logLevelStart());
  }

  Future<void> _leave() async {
    if (_won) {
      await NotificationService.instance.maybeAskAfterFirstWin(context);
      if (!mounted) return;
    }
    await _saveProgress();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _next() async {
    await NotificationService.instance.maybeAskAfterFirstWin(context);
    if (!mounted) return;
    if (widget.daily || _levelIndex >= LevelCatalog.count - 1) {
      Navigator.of(context).pop();
      return;
    }
    final lives = await _store.lives();
    if (!mounted) return;
    if (lives.isEmpty) {
      setState(() {
        _won = false;
        _lost = true;
        _noLives = true;
        _lives = 0;
      });
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(levelIndex: _levelIndex + 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.daily ? 'Daily Tide' : 'Level ${_levelIndex + 1}';
    final wait = _lifeClock.timeUntilNext(DateTime.now());
    final waitText = wait == null ? null : Economy.formatWait(wait);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _leave();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF12384F),
        body: GameBackdrop(
          child: !_ready
              ? const Center(child: CircularProgressIndicator(color: AppColors.parchment))
              : Stack(
              children: [
                Column(
                  children: [
                    ColoredBox(
                      color: const Color(0xEB16324F),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 14, 10),
                          child: Row(
                            children: [
                              _RoundIconButton(
                                icon: Icons.arrow_back_rounded,
                                onTap: _leave,
                              ),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    title.toUpperCase(),
                                    style: gameTitle(size: 28, color: AppColors.parchment),
                                  ),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  LifeHearts(lives: _lives, light: true, size: 22),
                                  Text(
                                    '${_board.remaining.length} LEFT',
                                    overflow: TextOverflow.ellipsis,
                                    style: chartCaption(size: 13, color: AppColors.gold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    VoyageTimerBar(progress: _voyageTimer?.value ?? 0),
                    if (_turning)
                      ColoredBox(
                        color: const Color(0xE6F3E6C8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Tap one arrow to turn it around.',
                            textAlign: TextAlign.center,
                            style: chartCaption(size: 14, color: AppColors.navy),
                          ),
                        ),
                      ),
                    Expanded(
                      child: ColoredBox(
                        color: const Color(0x94F3E6C8),
                        child: PuzzleBoard(
                          key: _boardKey,
                          board: _board,
                          hintId: _hintId,
                          turning: _turning,
                          onTapArrow: _tap,
                        ),
                      ),
                    ),
                    ColoredBox(
                      color: const Color(0xD1F3E6C8),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: ChartButton(
                                  label: _watchingAd ? 'LOADING' : 'HINT',
                                  badge: '$_hints',
                                  primary: false,
                                  onTap: _useHint,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ChartButton(
                                  label: 'RESTART',
                                  onTap: _restart,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_showHelp)
                  _GameMessage(
                    ribbon: 'How to play',
                    ribbonColor: AppColors.teal,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _HelpStep(
                          icon: Icons.touch_app_rounded,
                          text: 'Tap an arrow to send it off the board.',
                        ),
                        const _HelpStep(
                          icon: Icons.north_east_rounded,
                          text: 'It only leaves when the path ahead is clear.',
                        ),
                        const _HelpStep(
                          icon: Icons.favorite_rounded,
                          text: 'A blocked tap costs one life. Lives stay spent until the timer refills them.',
                        ),
                        const SizedBox(height: 16),
                        GameButton(
                          label: 'Got it',
                          onTap: () async {
                            await _store.markHelpSeen();
                            if (mounted) {
                              setState(() => _showHelp = false);
                              _syncVoyageTimer();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                if (_showTideHelp)
                  _GameMessage(
                    ribbon: 'Tide arrows',
                    ribbonColor: AppColors.goldDark,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const TideHelpDemo(),
                        const SizedBox(height: 16),
                        GameButton(
                          label: 'Got it',
                          onTap: () async {
                            await _store.markTideHelpSeen();
                            if (mounted) {
                              setState(() => _showTideHelp = false);
                              _syncVoyageTimer();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                if (_stuck && !_turning && !_lost && !_timedOut)
                  _GameMessage(
                    ribbon: 'No way out',
                    ribbonColor: AppColors.coral,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _board.canOfferAdTurn
                              ? 'Every remaining arrow is blocked. Watch an ad to turn one more arrow, or restart.'
                              : 'Every remaining arrow is blocked. Restart to try a new order.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35),
                        ),
                        const SizedBox(height: 16),
                        if (_board.canOfferAdTurn) ...[
                          GameButton(
                            label: _watchingAd ? 'Loading ad' : 'Watch ad',
                            onTap: _watchForTurn,
                          ),
                          const SizedBox(height: 10),
                        ],
                        GameButton(
                          label: 'Restart',
                          onTap: _restart,
                        ),
                      ],
                    ),
                  ),
                if (_won)
                  _GameMessage(
                    ribbon: widget.daily ? 'Daily clear' : 'Level clear',
                    ribbonColor: AppColors.gold,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _WinStars(lit: _starsEarned),
                        const SizedBox(height: 8),
                        Text(
                          _mistakes == 0 ? 'Clean run' : 'Board cleared',
                          style: gameTitle(size: 26),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.daily
                              ? (_dailyStreak > 1
                                  ? 'Streak $_dailyStreak. Come back tomorrow for a new board.'
                                  : 'Come back tomorrow for a new board.')
                              : _levelIndex % 10 == 9
                                  ? '${LevelCatalog.chapterName(_levelIndex)} complete.'
                                  : 'Every arrow found a way out.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (!widget.daily) ...[
                          const SizedBox(height: 8),
                          Text(
                            _mistakes == 0 ? 'No lives lost' : '$_mistakes ${_mistakes == 1 ? 'life' : 'lives'} used',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        GameButton(
                          label: widget.daily || _levelIndex >= LevelCatalog.count - 1
                              ? 'Back to levels'
                              : 'Next level',
                          onTap: _next,
                        ),
                      ],
                    ),
                  ),
                if (_timedOut && !_lost)
                  _GameMessage(
                    ribbon: 'Time is up',
                    ribbonColor: AppColors.coral,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'The boat reached the far side before every arrow left.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700, height: 1.35),
                        ),
                        const SizedBox(height: 16),
                        GameButton(
                          label: 'Restart',
                          onTap: _restart,
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _leave,
                          child: const Text(
                            'Back to map',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_lost)
                  _GameMessage(
                    ribbon: 'Out of hearts',
                    ribbonColor: AppColors.coral,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.heart_broken_rounded, color: AppColors.heart, size: 54),
                        const SizedBox(height: 8),
                        Text(
                          waitText == null
                              ? 'Watch a short ad for one life, or wait for the refill.'
                              : 'Next life in $waitText. Watch an ad to keep playing now.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35),
                        ),
                        const SizedBox(height: 16),
                        GameButton(
                          label: _watchingAd ? 'Loading ad' : 'Watch ad',
                          icon: Icons.favorite_rounded,
                          color: AppColors.coral,
                          shadow: const Color(0xFFB43C30),
                          onTap: _watchForHeart,
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _leave,
                          child: const Text(
                            'Back home',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_noLives && !_lost)
                  _GameMessage(
                    ribbon: 'No lives left',
                    ribbonColor: AppColors.coral,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          waitText == null
                              ? 'A life comes back every 10 minutes. Watch an ad to play now.'
                              : 'Next life in $waitText. Watch an ad to play now.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35),
                        ),
                        const SizedBox(height: 16),
                        GameButton(
                          label: _watchingAd ? 'Loading ad' : 'Watch ad',
                          icon: Icons.favorite_rounded,
                          color: AppColors.coral,
                          shadow: const Color(0xFFB43C30),
                          onTap: _watchForLife,
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _leave,
                          child: const Text(
                            'Back home',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ),
      ),
    );
  }
}

class _WinStars extends StatelessWidget {
  const _WinStars({required this.lit});

  final int lit;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (index) {
          final on = index < lit;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: Duration(milliseconds: 280 + index * 120),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(scale: value, child: child);
              },
              child: Icon(
                Icons.star_rounded,
                size: index == 1 ? 52 : 42,
                color: on ? AppColors.gold : AppColors.line,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: AppColors.parchment,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.navy),
      ),
    );
  }
}

class _HelpStep extends StatelessWidget {
  const _HelpStep({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.tealDark, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.25)),
          ),
        ],
      ),
    );
  }
}

class _GameMessage extends StatelessWidget {
  const _GameMessage({
    required this.ribbon,
    required this.child,
    required this.ribbonColor,
  });

  final String ribbon;
  final Widget child;
  final Color ribbonColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.elasticOut,
      builder: (context, value, _) {
        final fade = value.clamp(0.0, 1.0);
        return ColoredBox(
          color: Colors.black.withValues(alpha: 0.42 * fade),
          child: Center(
            child: Opacity(
              opacity: fade,
              child: Transform.scale(
                scale: 0.72 + (0.28 * value),
                child: Padding(
                  padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 380 ? 12 : 24),
                  child: GamePanel(
                    ribbon: ribbon,
                    ribbonColor: ribbonColor,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
