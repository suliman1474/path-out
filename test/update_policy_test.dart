import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/game/update_policy.dart';

void main() {
  test('no force update until a minimum version is set', () {
    expect(
      UpdatePolicy.requiresUpdate(currentVersionCode: 4, minVersionCode: 0),
      isFalse,
    );
  });

  test('force update when the installed build is older than the minimum', () {
    expect(
      UpdatePolicy.requiresUpdate(currentVersionCode: 4, minVersionCode: 5),
      isTrue,
    );
    expect(
      UpdatePolicy.requiresUpdate(currentVersionCode: 5, minVersionCode: 5),
      isFalse,
    );
  });
}
