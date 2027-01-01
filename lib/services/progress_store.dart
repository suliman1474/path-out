import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../game/economy.dart';
import '../game/levels.dart';
import '../game/models.dart';

class BoardProgress {
  const BoardProgress({
    required this.remaining,
    required this.mistakes,
    this.sandbars = const [],
    this.turned = const [],
    this.turnsLeft = 1,
    this.adTurnUsed = false,
    this.elapsedMs = 0,
  });

  final List<int> remaining;
  final int mistakes;
  final List<Cell> sandbars;
  final List<int> turned;
  final int turnsLeft;
  final bool adTurnUsed;
  final int elapsedMs;

  Map<String, Object> toJson() => {
        'remaining': remaining,
        'mistakes': mistakes,
        'sandbars': [
          for (final cell in sandbars) [cell.x, cell.y],
        ],
        'turned': turned,
        'turnsLeft': turnsLeft,
        'adTurnUsed': adTurnUsed,
        'elapsedMs': elapsedMs,
      };

  static BoardProgress? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final remainingRaw = raw['remaining'];
    if (remainingRaw is! List) return null;
    final remaining = [
      for (final value in remainingRaw)
        if (value is int) value else if (value is num) value.toInt(),
    ];
    if (remaining.isEmpty) return null;
    final mistakesRaw = raw['mistakes'];
    final mistakes = mistakesRaw is int
        ? mistakesRaw
        : mistakesRaw is num
            ? mistakesRaw.toInt()
            : 0;
    final sandbars = <Cell>[];
    final sandbarsRaw = raw['sandbars'];
    if (sandbarsRaw is List) {
      for (final value in sandbarsRaw) {
        if (value is List && value.length >= 2) {
          final x = value[0];
          final y = value[1];
          if (x is num && y is num) sandbars.add(Cell(x.toInt(), y.toInt()));
        }
      }
    }
    final turned = <int>[];
    final turnedRaw = raw['turned'];
    if (turnedRaw is List) {
      for (final value in turnedRaw) {
        if (value is int) {
          turned.add(value);
        } else if (value is num) {
          turned.add(value.toInt());
        }
      }
    }
    final turnsRaw = raw['turnsLeft'];
    final turnsLeft = turnsRaw is int
        ? turnsRaw
        : turnsRaw is num
            ? turnsRaw.toInt()
            : 1;
    final elapsedRaw = raw['elapsedMs'];
    final elapsedMs = elapsedRaw is int
        ? elapsedRaw
        : elapsedRaw is num
            ? elapsedRaw.toInt()
            : 0;
    return BoardProgress(
      remaining: remaining,
      mistakes: mistakes.clamp(0, 99),
      sandbars: sandbars,
      turned: turned,
      turnsLeft: turnsLeft.clamp(0, 1),
      adTurnUsed: raw['adTurnUsed'] == true,
      elapsedMs: elapsedMs.clamp(0, 24 * 60 * 60 * 1000),
    );
  }
}

class DailySnapshot {
  const DailySnapshot({
    required this.dayKey,
    required this.cleared,
    required this.streak,
  });

  final String dayKey;
  final bool cleared;
  final int streak;
}

class ProgressStore {
  static const _unlockedKey = 'path_out_unlocked';
  static const _seenHelpKey = 'path_out_seen_help';
  static const _seenTideHelpKey = 'path_out_seen_tide_demo';
  static const _livesKey = 'path_out_lives';
  static const _nextLifeKey = 'path_out_next_life';
  static const _hintDayKey = 'path_out_hint_day';
  static const _hintsLeftKey = 'path_out_hints_left';
  static const _starsKey = 'path_out_stars';
  static const _dailyDayKey = 'path_out_daily_day';
  static const _dailyClearedKey = 'path_out_daily_cleared';
  static const _streakKey = 'path_out_streak';
  static const _streakDayKey = 'path_out_streak_day';
  static const _boardsKey = 'path_out_boards';
  static const _dailyBoardKey = 'path_out_daily_board';
  static const _askedNotifyKey = 'path_out_asked_notify';
  static const _notifyEnabledKey = 'path_out_notify_enabled';

  Future<int> unlockedLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_unlockedKey) ?? 0;
  }

  Future<void> unlockThrough(int levelIndex) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_unlockedKey) ?? 0;
    if (levelIndex > current) {
      await prefs.setInt(_unlockedKey, levelIndex);
    }
  }

  Future<bool> seenHelp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seenHelpKey) ?? false;
  }

  Future<void> markHelpSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenHelpKey, true);
  }

  Future<bool> seenTideHelp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_seenTideHelpKey) ?? false;
  }

  Future<void> markTideHelpSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenTideHelpKey, true);
  }

  Future<bool> askedNotify() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_askedNotifyKey) ?? false;
  }

  Future<void> markAskedNotify() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askedNotifyKey, true);
  }

  Future<bool> notifyEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notifyEnabledKey) ?? false;
  }

  Future<void> setNotifyEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifyEnabledKey, enabled);
  }

  Future<LivesSnapshot> lives({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final clock = now ?? DateTime.now();
    final storedLives = prefs.getInt(_livesKey) ?? Economy.maxLives;
    final nextMs = prefs.getInt(_nextLifeKey);
    final ticked = Economy.tick(
      lives: storedLives,
      nextLifeAt: nextMs == null ? null : DateTime.fromMillisecondsSinceEpoch(nextMs),
      now: clock,
    );
    await _writeLives(prefs, ticked);
    return ticked;
  }

  Future<LivesSnapshot> spendLife({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final clock = now ?? DateTime.now();
    final current = await lives(now: clock);
    final next = Economy.spend(current, clock);
    await _writeLives(prefs, next);
    return next;
  }

  Future<LivesSnapshot> grantLife({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final clock = now ?? DateTime.now();
    final current = await lives(now: clock);
    final next = Economy.grant(current, clock);
    await _writeLives(prefs, next);
    return next;
  }

  Future<int> hintsLeft({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final today = Economy.dayKey(now ?? DateTime.now());
    final storedDay = prefs.getString(_hintDayKey);
    if (storedDay != today) {
      await prefs.setString(_hintDayKey, today);
      await prefs.setInt(_hintsLeftKey, Economy.dailyFreeHints);
      return Economy.dailyFreeHints;
    }
    return prefs.getInt(_hintsLeftKey) ?? Economy.dailyFreeHints;
  }

  Future<int> consumeHint({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final left = await hintsLeft(now: now);
    final next = (left - 1).clamp(0, Economy.dailyFreeHints);
    await prefs.setInt(_hintsLeftKey, next);
    return next;
  }

  Future<List<int>> starCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_starsKey);
    final values = List<int>.filled(LevelCatalog.count, 0);
    if (raw != null && raw.isNotEmpty) {
      final parts = raw.split(',');
      for (var i = 0; i < values.length && i < parts.length; i++) {
        values[i] = int.tryParse(parts[i]) ?? 0;
      }
    }
    final unlocked = prefs.getInt(_unlockedKey) ?? 0;
    var changed = false;
    for (var i = 0; i < unlocked && i < values.length; i++) {
      if (values[i] == 0) {
        values[i] = 1;
        changed = true;
      }
    }
    if (changed) {
      await prefs.setString(_starsKey, values.join(','));
    }
    return values;
  }

  Future<int> saveStars(int levelIndex, int stars) async {
    final prefs = await SharedPreferences.getInstance();
    final values = await starCounts();
    if (levelIndex < 0 || levelIndex >= values.length) return 0;
    if (stars > values[levelIndex]) {
      values[levelIndex] = stars.clamp(0, 3);
      await prefs.setString(_starsKey, values.join(','));
    }
    return values[levelIndex];
  }

  Future<DailySnapshot> daily({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final today = Economy.dayKey(now ?? DateTime.now());
    final storedDay = prefs.getString(_dailyDayKey);
    if (storedDay != today) {
      await prefs.setString(_dailyDayKey, today);
      await prefs.setBool(_dailyClearedKey, false);
    }
    return DailySnapshot(
      dayKey: today,
      cleared: prefs.getBool(_dailyClearedKey) ?? false,
      streak: prefs.getInt(_streakKey) ?? 0,
    );
  }

  Future<DailySnapshot> completeDaily({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final clock = now ?? DateTime.now();
    final today = Economy.dayKey(clock);
    final already = await daily(now: clock);
    if (already.cleared) return already;

    final yesterday = Economy.dayKey(clock.subtract(const Duration(days: 1)));
    final lastStreakDay = prefs.getString(_streakDayKey);
    final previous = prefs.getInt(_streakKey) ?? 0;
    final streak = lastStreakDay == yesterday ? previous + 1 : 1;
    await prefs.setBool(_dailyClearedKey, true);
    await prefs.setInt(_streakKey, streak);
    await prefs.setString(_streakDayKey, today);
    return DailySnapshot(dayKey: today, cleared: true, streak: streak);
  }

  Future<BoardProgress?> boardProgress(int levelIndex) async {
    final prefs = await SharedPreferences.getInstance();
    final boards = _readBoards(prefs);
    return BoardProgress.fromJson(boards['$levelIndex']);
  }

  Future<void> saveBoardProgress(int levelIndex, BoardProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    final boards = _readBoards(prefs);
    boards['$levelIndex'] = progress.toJson();
    await prefs.setString(_boardsKey, jsonEncode(boards));
  }

  Future<void> clearBoardProgress(int levelIndex) async {
    final prefs = await SharedPreferences.getInstance();
    final boards = _readBoards(prefs);
    if (boards.remove('$levelIndex') == null) return;
    await prefs.setString(_boardsKey, jsonEncode(boards));
  }

  Future<BoardProgress?> dailyBoardProgress({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_dailyBoardKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final today = Economy.dayKey(now ?? DateTime.now());
      if (decoded['day'] != today) return null;
      return BoardProgress.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDailyBoardProgress(BoardProgress progress, {DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _dailyBoardKey,
      jsonEncode({
        'day': Economy.dayKey(now ?? DateTime.now()),
        ...progress.toJson(),
      }),
    );
  }

  Future<void> clearDailyBoardProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dailyBoardKey);
  }

  Map<String, dynamic> _readBoards(SharedPreferences prefs) {
    final raw = prefs.getString(_boardsKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return {
          for (final entry in decoded.entries) '${entry.key}': entry.value,
        };
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  Future<void> _writeLives(SharedPreferences prefs, LivesSnapshot snapshot) async {
    await prefs.setInt(_livesKey, snapshot.lives);
    if (snapshot.nextLifeAt == null) {
      await prefs.remove(_nextLifeKey);
    } else {
      await prefs.setInt(_nextLifeKey, snapshot.nextLifeAt!.millisecondsSinceEpoch);
    }
  }
}
