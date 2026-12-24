import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart';

/// Loads and caches OpenFreeMap MapLibre vector styles (free, zero API key)
/// for Poiana Brașov so map labels stay 100% upright under any rotation
/// (including Postăvarul-Up 180°).
class PoianaVectorStyleService {
  static const String kLightStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';
  static const String kDarkStyleUrl =
      'https://tiles.openfreemap.org/styles/dark';

  const PoianaVectorStyleService();

  static String styleUrlForBrightness({required bool isDark}) =>
      isDark ? kDarkStyleUrl : kLightStyleUrl;

  /// Fetches (or loads from local disk cache) the compiled [Style] for the
  /// requested theme brightness and label language (`'ro'` or `'en'`).
  /// Returns `null` if offline before first cache or in headless widget tests,
  /// allowing the map to fall back seamlessly to raster tiles.
  Future<Style?> loadStyle({
    required bool isDark,
    required String langCode,
  }) async {
    try {
      final reader = StyleReader(
        uri: styleUrlForBrightness(isDark: isDark),
        language: langCode,
        cache: true,
        refreshAfter: const Duration(hours: 24),
      );
      return await reader.read();
    } catch (_) {
      return null;
    }
  }
}
