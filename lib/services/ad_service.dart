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
  Completer<void>? _initCompleter;
  Future<void>? _rewardedLoad;
  Future<void>? _interstitialLoad;

  Future<void> init() async {
    if (_ready) return;
    final existing = _initCompleter;
    if (existing != null) return existing.future;

    final started = Completer<void>();
    _initCompleter = started;
    try {
      await MobileAds.instance.initialize();
      _ready = true;
      unawaited(preload());
    } catch (error) {
      debugPrint('Ads init failed: $error');
    } finally {
      if (!started.isCompleted) started.complete();
      _initCompleter = null;
    }
  }

  Future<void> preload() async {
    if (!_ready) await init();
    await Future.wait([_loadInterstitial(), _loadRewarded()]);
  }

  Future<void> _loadInterstitial() {
    if (!_ready || _interstitial != null) return Future.value();
    return _interstitialLoad ??= _fetchInterstitial().whenComplete(() {
      _interstitialLoad = null;
    });
  }

  Future<void> _fetchInterstitial() async {
    final completer = Completer<void>();
    await InterstitialAd.load(
      adUnitId: _interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          if (!completer.isCompleted) completer.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial failed: $error');
          if (!completer.isCompleted) completer.complete();
        },
      ),
    );
    return completer.future;
  }

  Future<void> _loadRewarded() {
    if (!_ready || _rewarded != null) return Future.value();
    return _rewardedLoad ??= _fetchRewarded().whenComplete(() {
      _rewardedLoad = null;
    });
  }

  Future<void> _fetchRewarded() async {
    final completer = Completer<void>();
    await RewardedAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          if (!completer.isCompleted) completer.complete();
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded failed: $error');
          if (!completer.isCompleted) completer.complete();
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
        if (!done.isCompleted) done.complete();
        unawaited(_loadInterstitial());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!done.isCompleted) done.complete();
        unawaited(_loadInterstitial());
      },
    );
    await ad.show();
    await done.future;
  }

  Future<RewardedOutcome> showRewarded() async {
    if (!_ready) await init();
    for (var attempt = 0; attempt < 3 && _rewarded == null; attempt++) {
      await _loadRewarded();
      if (_rewarded != null) break;
      await Future<void>.delayed(Duration(milliseconds: 500 * (attempt + 1)));
    }
    final ad = _rewarded;
    if (ad == null) return RewardedOutcome.unavailable;
    _rewarded = null;
    final done = Completer<RewardedOutcome>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) async {
        // Android can deliver the reward just after dismiss.
        await Future<void>.delayed(const Duration(milliseconds: 450));
        ad.dispose();
        _lastFullScreenAt = DateTime.now();
        if (!done.isCompleted) {
          done.complete(earned ? RewardedOutcome.earned : RewardedOutcome.dismissed);
        }
        unawaited(_loadRewarded());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded show failed: $error');
        ad.dispose();
        if (!done.isCompleted) done.complete(RewardedOutcome.unavailable);
        unawaited(_loadRewarded());
      },
    );
    await ad.show(onUserEarnedReward: (_, _) {
      earned = true;
    });
    return done.future;
  }
}

enum RewardedOutcome { earned, dismissed, unavailable }
