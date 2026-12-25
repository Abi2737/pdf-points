import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Lightweight platform bridge for Android 13+ foreground notification
/// permission (`POST_NOTIFICATIONS`) and battery optimization checks.
///
/// Safe no-op on iOS, Web, desktop, and unit/widget tests where the native
/// channel is not registered.
class AndroidTrackingPlatform {
  static const MethodChannel _channel =
      MethodChannel('ro.pdfcamps.pdfpoints/tracking_platform');

  const AndroidTrackingPlatform();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Requests Android 13+ `POST_NOTIFICATIONS` runtime permission so the
  /// persistent GPX Foreground Service notification is visible in the status bar.
  Future<bool> requestNotificationPermission() async {
    if (!_isAndroid) return true;
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestNotificationPermission');
      return granted ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  /// Returns `true` when Android battery optimization is set to Unrestricted
  /// (or on non-Android platforms).
  Future<bool> isIgnoringBatteryOptimizations() async {
    if (!_isAndroid) return true;
    try {
      final ignored =
          await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      return ignored ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  /// Opens App Info / Battery settings on Android so the instructor can set
  /// battery usage to Unrestricted for all-day background GPX recording.
  Future<bool> openBatteryOptimizationSettings() async {
    if (!_isAndroid) return false;
    try {
      final opened =
          await _channel.invokeMethod<bool>('openBatteryOptimizationSettings');
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
