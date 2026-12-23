import '../game/economy.dart';

enum ReminderKind { livesFull, dailyBoard }

class ReminderPlan {
  const ReminderPlan({
    required this.kind,
    required this.when,
  });

  final ReminderKind kind;
  final DateTime when;

  String get title => switch (kind) {
        ReminderKind.livesFull => 'Lives are full',
        ReminderKind.dailyBoard => 'Daily board is waiting',
      };

  String get body => switch (kind) {
        ReminderKind.livesFull => 'Your hearts are back. Ready for another board?',
        ReminderKind.dailyBoard => 'Today\'s puzzle is ready. Keep your streak going.',
      };
}

class ReminderPlanner {
  static const quietStartHour = 22;
  static const quietEndHour = 8;
  static const dailyHour = 19;

  static DateTime? livesFullAt(LivesSnapshot lives) {
    if (lives.isFull || lives.nextLifeAt == null) return null;
    final missing = Economy.maxLives - lives.lives;
    return lives.nextLifeAt!.add(Economy.regen * (missing - 1));
  }

  static DateTime applyQuietHours(DateTime when) {
    final local = when.toLocal();
    if (local.hour >= quietStartHour) {
      return DateTime(local.year, local.month, local.day + 1, quietEndHour);
    }
    if (local.hour < quietEndHour) {
      return DateTime(local.year, local.month, local.day, quietEndHour);
    }
    return local;
  }

  static ReminderPlan? plan({
    required LivesSnapshot lives,
    required bool dailyCleared,
    required DateTime now,
  }) {
    final clock = now.toLocal();
    final fullAt = livesFullAt(lives);
    if (fullAt != null) {
      final readyAt = fullAt.isAfter(clock) ? fullAt : clock.add(const Duration(minutes: 1));
      return ReminderPlan(
        kind: ReminderKind.livesFull,
        when: applyQuietHours(readyAt),
      );
    }
    if (dailyCleared) return null;

    var dailyAt = DateTime(clock.year, clock.month, clock.day, dailyHour);
    if (!dailyAt.isAfter(clock)) {
      dailyAt = dailyAt.add(const Duration(days: 1));
    }
    return ReminderPlan(
      kind: ReminderKind.dailyBoard,
      when: applyQuietHours(dailyAt),
    );
  }
}
