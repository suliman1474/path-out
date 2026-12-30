import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../game/update_policy.dart';

class UpdateService {
  UpdateService._();

  static final instance = UpdateService._();

  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.pathout.path_out';
  static const _minVersionKey = 'min_version_code';

  static bool? requiredOverride;

  bool get _firebaseReady {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isUpdateRequired() async {
    final override = requiredOverride;
    if (override != null) return override;
    if (!_firebaseReady) return false;

    try {
      final info = await PackageInfo.fromPlatform();
      final current = int.tryParse(info.buildNumber) ?? 0;
      final remote = FirebaseRemoteConfig.instance;
      await remote.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 8),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );
      await remote.setDefaults(const {_minVersionKey: 0});
      await remote.fetchAndActivate();
      return UpdatePolicy.requiresUpdate(
        currentVersionCode: current,
        minVersionCode: remote.getInt(_minVersionKey),
      );
    } catch (error) {
      debugPrint('Update check failed: $error');
      return false;
    }
  }

  Future<void> startUpdate() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final info = await InAppUpdate.checkForUpdate();
        if (info.updateAvailability == UpdateAvailability.updateAvailable &&
            info.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
          return;
        }
      } catch (error) {
        debugPrint('In-app update failed: $error');
      }
    }

    final uri = Uri.parse(playStoreUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
