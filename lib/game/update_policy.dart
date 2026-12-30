class UpdatePolicy {
  static bool requiresUpdate({
    required int currentVersionCode,
    required int minVersionCode,
  }) {
    if (minVersionCode <= 0) return false;
    return currentVersionCode < minVersionCode;
  }
}
