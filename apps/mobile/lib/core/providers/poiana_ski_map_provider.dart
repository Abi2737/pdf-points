import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/poiana_ski_map_models.dart';

const String kPoianaSkiGeometryAssetPath = 'assets/map/poiana_ski_geometry.json';

/// Loads the bundled offline OpenStreetMap geometry for Poiana Brașov pistes,
/// lifts (`A`–`J`), and instructor meeting points once per app session.
final poianaSkiMapDataProvider = FutureProvider<PoianaSkiMapData>((ref) async {
  final raw = await rootBundle.loadString(kPoianaSkiGeometryAssetPath);
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  return PoianaSkiMapData.fromJson(decoded);
});

/// Currently highlighted piste, lift, or meeting point on the interactive map.
final selectedMapFeatureProvider =
    StateProvider<PoianaMapSelection?>((ref) => null);
