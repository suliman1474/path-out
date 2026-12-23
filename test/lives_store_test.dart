import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a spent life stays spent after reload until 10 minutes pass', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    final start = DateTime(2026, 12, 22, 10);

    final afterLoss = await store.spendLife(now: start);
    expect(afterLoss.lives, 2);

    final reloaded = ProgressStore();
    final sameSession = await reloaded.lives(now: start.add(const Duration(minutes: 3)));
    expect(sameSession.lives, 2);
    expect(sameSession.nextLifeAt, start.add(const Duration(minutes: 10)));

    final restored = await reloaded.lives(now: start.add(const Duration(minutes: 10)));
    expect(restored.lives, 3);
    expect(restored.nextLifeAt, isNull);
  });
}
