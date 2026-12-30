import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';

class AnalyticsService {
  AnalyticsService._();

  static final instance = AnalyticsService._();

  bool get _ready {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> init() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
    } catch (_) {}
  }

  Future<void> levelStart({
    required int level,
    required bool daily,
    required bool tides,
  }) {
    return _log('level_start', {
      'level': daily ? 0 : level,
      'daily': daily ? 1 : 0,
      'tides': tides ? 1 : 0,
    });
  }

  Future<void> levelWin({
    required int level,
    required bool daily,
    required int mistakes,
    required int stars,
  }) {
    return _log('level_win', {
      'level': daily ? 0 : level,
      'daily': daily ? 1 : 0,
      'mistakes': mistakes,
      'stars': stars,
    });
  }

  Future<void> levelFail({
    required int level,
    required bool daily,
    required String reason,
  }) {
    return _log('level_fail', {
      'level': daily ? 0 : level,
      'daily': daily ? 1 : 0,
      'reason': reason,
    });
  }

  Future<void> levelRestart({
    required int level,
    required bool daily,
  }) {
    return _log('level_restart', {
      'level': daily ? 0 : level,
      'daily': daily ? 1 : 0,
    });
  }

  Future<void> tideStuck({
    required int level,
    required bool daily,
    required int turnsLeft,
    required bool adTurnUsed,
  }) {
    return _log('tide_stuck', {
      'level': daily ? 0 : level,
      'daily': daily ? 1 : 0,
      'turns_left': turnsLeft,
      'ad_turn_used': adTurnUsed ? 1 : 0,
    });
  }

  Future<void> turnUsed({
    required int level,
    required bool daily,
    required bool fromAd,
  }) {
    return _log('turn_used', {
      'level': daily ? 0 : level,
      'daily': daily ? 1 : 0,
      'from_ad': fromAd ? 1 : 0,
    });
  }

  Future<void> hintUsed({
    required int level,
    required bool daily,
    required bool fromAd,
  }) {
    return _log('hint_used', {
      'level': daily ? 0 : level,
      'daily': daily ? 1 : 0,
      'from_ad': fromAd ? 1 : 0,
    });
  }

  Future<void> rewardAd({required String reward}) {
    return _log('reward_ad', {'reward': reward});
  }

  Future<void> _log(String name, Map<String, Object> parameters) async {
    if (!_ready) return;
    try {
      await FirebaseAnalytics.instance.logEvent(name: name, parameters: parameters);
    } catch (_) {}
  }
}
