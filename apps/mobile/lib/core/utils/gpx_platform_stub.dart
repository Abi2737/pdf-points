/// Non-web stub (Android/iOS native use Geolocator ForegroundNotificationConfig / AppleSettings).
bool acquirePwaWakeLock() => false;

void releasePwaWakeLock() {}

/// Returns false on native platforms so callers fall back to Share.shareXFiles.
bool downloadGpxInBrowser({
  required String filename,
  required String xmlContent,
}) =>
    false;
