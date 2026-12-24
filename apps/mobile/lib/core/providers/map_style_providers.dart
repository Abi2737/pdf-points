import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/logic/poiana_tile_math.dart';
import '../services/map/poiana_vector_style_service.dart';

const _kMapBaseModePrefKey = 'pdf_points_map_base_mode';

/// Controls whether live OpenFreeMap vector tiles are loaded.
/// Override to `false` in headless widget tests to keep them 100% offline
/// and deterministic without spawning vector decode isolates.
final vectorMapEnabledProvider = Provider<bool>((ref) => true);

final poianaVectorStyleServiceProvider = Provider<PoianaVectorStyleService>(
  (ref) => const PoianaVectorStyleService(),
);

/// Persisted user preference for the base map layer (`vector` vs `satellite`).
class MapBaseModeNotifier extends StateNotifier<PoianaMapBaseMode> {
  MapBaseModeNotifier() : super(PoianaMapBaseMode.vector) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kMapBaseModePrefKey);
      if (raw == 'satellite') {
        state = PoianaMapBaseMode.satellite;
      } else if (raw == 'vector') {
        state = PoianaMapBaseMode.vector;
      }
    } catch (_) {}
  }

  Future<void> setMode(PoianaMapBaseMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kMapBaseModePrefKey, mode.name);
    } catch (_) {}
  }

  Future<void> toggle() => setMode(
        state == PoianaMapBaseMode.vector
            ? PoianaMapBaseMode.satellite
            : PoianaMapBaseMode.vector,
      );
}

final mapBaseModeProvider =
    StateNotifierProvider<MapBaseModeNotifier, PoianaMapBaseMode>(
  (ref) => MapBaseModeNotifier(),
);

typedef VectorStyleKey = ({bool isDark, String langCode});

/// Loads and retains the compiled OpenFreeMap [Style] per brightness & locale.
/// Kept alive once successfully loaded so switching tabs never re-fetches it.
final poianaVectorStyleProvider =
    FutureProvider.autoDispose.family<Style?, VectorStyleKey>((ref, key) async {
  if (!ref.watch(vectorMapEnabledProvider)) return null;
  final service = ref.watch(poianaVectorStyleServiceProvider);
  final style = await service.loadStyle(
    isDark: key.isDark,
    langCode: key.langCode,
  );
  if (style != null) {
    ref.keepAlive();
    ref.onDispose(style.dispose);
  }
  return style;
});
