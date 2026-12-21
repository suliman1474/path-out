class AdPolicy {
  static const graceLevels = 3;
  static const levelsBetweenAds = 2;
  static const interstitialCooldown = Duration(seconds: 120);

  static bool allowInterstitial({
    required int clearedLevelIndex,
    required int clearsSinceAd,
    required DateTime? lastFullScreenAt,
    required DateTime now,
    required bool adReady,
  }) {
    if (clearedLevelIndex < graceLevels) return false;
    if (clearsSinceAd < levelsBetweenAds) return false;
    if (lastFullScreenAt != null &&
        now.difference(lastFullScreenAt) < interstitialCooldown) {
      return false;
    }
    return adReady;
  }
}
