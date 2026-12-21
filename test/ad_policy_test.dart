import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/services/ad_policy.dart';

void main() {
  final now = DateTime(2026, 12, 21, 23);

  test('no interstitial during the first three clears', () {
    expect(
      AdPolicy.allowInterstitial(
        clearedLevelIndex: 2,
        clearsSinceAd: 4,
        lastFullScreenAt: null,
        now: now,
        adReady: true,
      ),
      isFalse,
    );
  });

  test('interstitial waits for two later clears and a cooldown', () {
    expect(
      AdPolicy.allowInterstitial(
        clearedLevelIndex: 3,
        clearsSinceAd: 1,
        lastFullScreenAt: null,
        now: now,
        adReady: true,
      ),
      isFalse,
    );
    expect(
      AdPolicy.allowInterstitial(
        clearedLevelIndex: 4,
        clearsSinceAd: 2,
        lastFullScreenAt: now.subtract(const Duration(seconds: 30)),
        now: now,
        adReady: true,
      ),
      isFalse,
    );
    expect(
      AdPolicy.allowInterstitial(
        clearedLevelIndex: 4,
        clearsSinceAd: 2,
        lastFullScreenAt: now.subtract(const Duration(seconds: 121)),
        now: now,
        adReady: true,
      ),
      isTrue,
    );
  });
}
