import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/economy.dart';
import 'package:path_out/services/reminder_plan.dart';

void main() {
  test('lives full reminder waits until every heart is back', () {
    final now = DateTime(2026, 12, 23, 10);
    final lives = LivesSnapshot(
      lives: 0,
      nextLifeAt: now.add(const Duration(minutes: 10)),
    );

    expect(
      ReminderPlanner.livesFullAt(lives),
      now.add(const Duration(minutes: 30)),
    );

    final plan = ReminderPlanner.plan(
      lives: lives,
      dailyCleared: false,
      now: now,
    );
    expect(plan?.kind, ReminderKind.livesFull);
    expect(plan?.when, now.add(const Duration(minutes: 30)));
  });

  test('quiet hours move a late refill to the next morning', () {
    final fullAt = DateTime(2026, 12, 23, 22, 40);
    expect(
      ReminderPlanner.applyQuietHours(fullAt),
      DateTime(2026, 12, 24, 8),
    );
  });

  test('daily reminder is used when lives are already full', () {
    final now = DateTime(2026, 12, 23, 10);
    final plan = ReminderPlanner.plan(
      lives: const LivesSnapshot(lives: 3, nextLifeAt: null),
      dailyCleared: false,
      now: now,
    );
    expect(plan?.kind, ReminderKind.dailyBoard);
    expect(plan?.when, DateTime(2026, 12, 23, 19));
  });

  test('no reminder is planned after the daily board is cleared', () {
    final plan = ReminderPlanner.plan(
      lives: const LivesSnapshot(lives: 3, nextLifeAt: null),
      dailyCleared: true,
      now: DateTime(2026, 12, 23, 10),
    );
    expect(plan, isNull);
  });
}
