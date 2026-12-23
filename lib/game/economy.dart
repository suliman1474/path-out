class LivesSnapshot {
  const LivesSnapshot({
    required this.lives,
    required this.nextLifeAt,
  });

  final int lives;
  final DateTime? nextLifeAt;

  bool get isFull => lives >= Economy.maxLives;
  bool get isEmpty => lives <= 0;

  Duration? timeUntilNext(DateTime now) {
    if (isFull || nextLifeAt == null) return null;
    final left = nextLifeAt!.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  double refillProgress(DateTime now) {
    if (isFull) return 1;
    final left = timeUntilNext(now);
    if (left == null) return 0;
    final done = Economy.regen - left;
    return (done.inMilliseconds / Economy.regen.inMilliseconds).clamp(0.0, 1.0);
  }
}

class Economy {
  static const maxLives = 3;
  static const regen = Duration(minutes: 10);
  static const dailyFreeHints = 2;

  static LivesSnapshot tick({
    required int lives,
    required DateTime? nextLifeAt,
    required DateTime now,
  }) {
    var current = lives.clamp(0, maxLives);
    var next = nextLifeAt;
    if (current >= maxLives) {
      return const LivesSnapshot(lives: maxLives, nextLifeAt: null);
    }
    next ??= now.add(regen);
    while (current < maxLives && !now.isBefore(next!)) {
      current += 1;
      next = current >= maxLives ? null : next.add(regen);
    }
    return LivesSnapshot(lives: current, nextLifeAt: next);
  }

  static LivesSnapshot spend(LivesSnapshot current, DateTime now) {
    final ticked = tick(
      lives: current.lives,
      nextLifeAt: current.nextLifeAt,
      now: now,
    );
    if (ticked.lives <= 0) return ticked;
    final nextLives = ticked.lives - 1;
    final nextAt = ticked.isFull ? now.add(regen) : ticked.nextLifeAt;
    return LivesSnapshot(lives: nextLives, nextLifeAt: nextAt);
  }

  static LivesSnapshot grant(LivesSnapshot current, DateTime now) {
    final ticked = tick(
      lives: current.lives,
      nextLifeAt: current.nextLifeAt,
      now: now,
    );
    if (ticked.isFull) return ticked;
    final nextLives = ticked.lives + 1;
    return LivesSnapshot(
      lives: nextLives,
      nextLifeAt: nextLives >= maxLives ? null : ticked.nextLifeAt,
    );
  }

  static String dayKey(DateTime now) {
    final local = now.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  static int starsForHearts(int heartsLeft) => heartsLeft.clamp(1, 3);

  static String formatWait(Duration wait) {
    final total = wait.inSeconds.clamp(0, 24 * 3600);
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
