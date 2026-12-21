import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/economy.dart';

void main() {
  final start = DateTime(2026, 12, 22, 10);

  test('a missing life returns after 10 minutes', () {
    final spent = Economy.spend(
      const LivesSnapshot(lives: 3, nextLifeAt: null),
      start,
    );
    expect(spent.lives, 2);
    expect(spent.nextLifeAt, start.add(const Duration(minutes: 10)));

    final later = Economy.tick(
      lives: spent.lives,
      nextLifeAt: spent.nextLifeAt,
      now: start.add(const Duration(minutes: 10)),
    );
    expect(later.lives, 3);
    expect(later.nextLifeAt, isNull);
  });

  test('three missing lives take 30 minutes to refill', () {
    var snapshot = const LivesSnapshot(lives: 3, nextLifeAt: null);
    snapshot = Economy.spend(snapshot, start);
    snapshot = Economy.spend(snapshot, start);
    snapshot = Economy.spend(snapshot, start);
    expect(snapshot.lives, 0);

    final after20 = Economy.tick(
      lives: snapshot.lives,
      nextLifeAt: snapshot.nextLifeAt,
      now: start.add(const Duration(minutes: 20)),
    );
    expect(after20.lives, 2);

    final after30 = Economy.tick(
      lives: snapshot.lives,
      nextLifeAt: snapshot.nextLifeAt,
      now: start.add(const Duration(minutes: 30)),
    );
    expect(after30.lives, 3);
  });

  test('stars follow remaining hearts', () {
    expect(Economy.starsForHearts(3), 3);
    expect(Economy.starsForHearts(2), 2);
    expect(Economy.starsForHearts(1), 1);
  });
}
