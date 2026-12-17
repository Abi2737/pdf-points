import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/lift_models.dart';

class SavedLiftPrefs {
  final String? lastLiftId;
  final LiftPricingMode pricingMode;
  final String? tourLocation;
  final String? tourLiftName;
  final String? tourCostRon;
  final bool tourPaidDirectly;
  final Set<String> unselectedPersonIds;

  const SavedLiftPrefs({
    this.lastLiftId,
    this.pricingMode = LiftPricingMode.points,
    this.tourLocation,
    this.tourLiftName,
    this.tourCostRon,
    this.tourPaidDirectly = false,
    this.unselectedPersonIds = const {},
  });

  Map<String, dynamic> toJson() => {
        'lastLiftId': lastLiftId,
        'pricingMode': pricingMode == LiftPricingMode.directRon ? 'direct_ron' : 'points',
        'tourLocation': tourLocation,
        'tourLiftName': tourLiftName,
        'tourCostRon': tourCostRon,
        'tourPaidDirectly': tourPaidDirectly,
        'unselectedPersonIds': unselectedPersonIds.toList(),
      };

  factory SavedLiftPrefs.fromJson(Map<String, dynamic> json) {
    final rawUnselected = json['unselectedPersonIds'];
    return SavedLiftPrefs(
      lastLiftId: json['lastLiftId'] as String?,
      pricingMode: json['pricingMode'] == 'direct_ron'
          ? LiftPricingMode.directRon
          : LiftPricingMode.points,
      tourLocation: json['tourLocation'] as String?,
      tourLiftName: json['tourLiftName'] as String?,
      tourCostRon: json['tourCostRon'] as String?,
      tourPaidDirectly: json['tourPaidDirectly'] == true,
      unselectedPersonIds: rawUnselected is List
          ? rawUnselected.whereType<String>().toSet()
          : const {},
    );
  }
}

/// Persists the instructor's last-used lift & participant selection per camp
/// so the Add Lifts modal opens with their latest choices pre-selected.
class LiftPreferencesService {
  static String _key(String campId) => 'pdf_points_last_lift_prefs_$campId';

  static Future<SavedLiftPrefs> load(String campId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(campId));
      if (raw != null && raw.isNotEmpty) {
        return SavedLiftPrefs.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
    return const SavedLiftPrefs();
  }

  static Future<void> save(String campId, SavedLiftPrefs data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(campId), jsonEncode(data.toJson()));
    } catch (_) {}
  }
}
