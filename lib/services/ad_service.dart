import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_policy.dart';

class AdService {
  AdService._();
  static final AdService instance = AdService._();

  static const _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const _testRewardedId = 'ca-app-pub-3940256099942544/5224354917';
  static const _liveInterstitialId = 'ca-app-pub-7492636606257482/7593514864';
  static const _liveRewardedId = 'ca-app-pub-7492636606257482/9533282494';

  static String get _interstitialId =>
      kReleaseMode ? _liveInterstitialId : _testInterstitialId;
  static String get _rewardedId => kReleaseMode ? _liveRewardedId : _testRewardedId;

  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  DateTime? _lastFullScreenAt;
  int _clearsSinceAd = 0;
  bool _ready = false;
  bool _starting = false;

  Future<void> init() async {
    if (_ready || _starting) return;
    _starting = true;
    try {
      await MobileAds.instance.initialize();
      _ready = true;
      unawaited(preload());
    } catch (error) {
      debugPrint('Ads init failed: $error');
    } finally {
      _starting = false;
    }
  }

  Future<void> preload() async {
    if (!_ready) await init();
    await Future.wait([_loadInterstitial(), _loadRewarded()]);
  }

  Future<void> _loadInterstitial() async {
    if (!_ready || _interstitial != null) return;
    final completer = Completer<void>();
    await InterstitialAd.load(
      adUnitId: _interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          completer.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial failed: $error');
          completer.complete();
        },
      ),
    );
    return completer.future;
  }

  Future<void> _loadRewarded() async {
    if (!_ready || _rewarded != null) return;
    final completer = Completer<void>();
    await RewardedAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          completer.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded failed: $error');
          completer.complete();
        },
      ),
    );
    return completer.future;
  }

  Future<void> showInterstitialIfNeeded(int clearedLevelIndex) async {
    if (clearedLevelIndex < AdPolicy.graceLevels) {
      unawaited(_loadInterstitial());
      return;
    }
    _clearsSinceAd += 1;
    final allowed = AdPolicy.allowInterstitial(
      clearedLevelIndex: clearedLevelIndex,
      clearsSinceAd: _clearsSinceAd,
      lastFullScreenAt: _lastFullScreenAt,
      now: DateTime.now(),
      adReady: _interstitial != null,
    );
    if (!allowed) {
      unawaited(_loadInterstitial());
      return;
    }
    final ad = _interstitial;
    if (ad == null) return;
    _interstitial = null;
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastFullScreenAt = DateTime.now();
        _clearsSinceAd = 0;
        done.complete();
        unawaited(_loadInterstitial());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        done.complete();
        unawaited(_loadInterstitial());
      },
    );
    await ad.show();
    await done.future;
  }

  Future<bool> showRewarded() async {
    if (!_ready) await init();
    if (_rewarded == null) {
      await _loadRewarded();
    }
    final ad = _rewarded;
    if (ad == null) return false;
    _rewarded = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastFullScreenAt = DateTime.now();
        if (!done.isCompleted) done.complete(earned);
        unawaited(_loadRewarded());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!done.isCompleted) done.complete(false);
        unawaited(_loadRewarded());
      },
    );
    await ad.show(onUserEarnedReward: (_, _) {
      earned = true;
    });
    return done.future;
  }
}
