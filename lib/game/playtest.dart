import 'package:flutter/foundation.dart';

class Playtest {
  static bool? unlockAllOverride;

  static bool get unlockAll => unlockAllOverride ?? kDebugMode;
}
