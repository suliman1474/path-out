import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/levels.dart';
import 'package:path_out/game/models.dart';
import 'package:path_out/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a mid-level board stays saved until it is cleared', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    final level = LevelCatalog.byIndex(0);
    final remaining = [for (final arrow in level.arrows.skip(2)) arrow.id];

    await store.saveBoardProgress(
      0,
      BoardProgress(remaining: remaining, mistakes: 1),
    );

    final reloaded = await ProgressStore().boardProgress(0);
    expect(reloaded, isNotNull);
    expect(reloaded!.remaining, remaining);
    expect(reloaded.mistakes, 1);
    expect(reloaded.elapsedMs, 0);

    final restored = BoardState(level, remainingIds: reloaded.remaining);
    expect(restored.remaining.length, remaining.length);
    expect(restored.remaining.contains(level.arrows.first.id), isFalse);

    await store.clearBoardProgress(0);
    expect(await store.boardProgress(0), isNull);
  });

  test('sandbars, turned arrows, and turns left stay with a mid-level board', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    final level = LevelCatalog.byIndex(49);
    final remaining = [for (final arrow in level.arrows.skip(1)) arrow.id];
    final sandbar = level.arrows.firstWhere((arrow) => arrow.tide).sandbar!;

    await store.saveBoardProgress(
      49,
      BoardProgress(
        remaining: remaining,
        mistakes: 0,
        sandbars: [sandbar],
        turned: [remaining.first],
        turnsLeft: 1,
        adTurnUsed: true,
        elapsedMs: 18400,
      ),
    );

    final reloaded = await ProgressStore().boardProgress(49);
    expect(reloaded, isNotNull);
    expect(reloaded!.sandbars, [sandbar]);
    expect(reloaded.turned, [remaining.first]);
    expect(reloaded.turnsLeft, 1);
    expect(reloaded.adTurnUsed, isTrue);
    expect(reloaded.elapsedMs, 18400);

    final restored = BoardState(
      level,
      remainingIds: reloaded.remaining,
      sandbars: reloaded.sandbars,
      turnedIds: reloaded.turned,
      turnsLeft: reloaded.turnsLeft,
      adTurnUsed: reloaded.adTurnUsed,
    );
    expect(restored.sandbars, {sandbar});
    expect(restored.arrowById(remaining.first).turned, isTrue);
    expect(restored.turnsLeft, 1);
    expect(restored.adTurnUsed, isTrue);
    expect(restored.fresh, isFalse);
  });

  test('daily board progress is ignored on the next day', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    final today = DateTime(2026, 12, 22, 10);
    await store.saveDailyBoardProgress(
      const BoardProgress(remaining: [1, 2, 3], mistakes: 0),
      now: today,
    );

    expect(await store.dailyBoardProgress(now: today), isNotNull);
    expect(
      await store.dailyBoardProgress(now: today.add(const Duration(days: 1))),
      isNull,
    );
  });
}
