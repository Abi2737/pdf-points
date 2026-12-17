import '../../domain/models/camp_models.dart';

const String kPoianaBrasovLocation = 'Poiana Brașov';

/// Center & radius covering Poiana Brașov resort + Postăvarul ski area.
const double kPoianaGeofenceLat = 45.5815;
const double kPoianaGeofenceLng = 25.5535;
const double kPoianaGeofenceRadiusMeters = 4200;

/// Duplicate lift detection window (3 minutes).
const Duration kDuplicateLiftWindow = Duration(minutes: 3);

/// Low card balance warning threshold (points).
const int kLowCardPointsThreshold = 20;

const Map<LiftType, String> kLiftIcons = {
  LiftType.cableCar: 'assets/images/skilifts/cable-car-2.png',
  LiftType.gondola: 'assets/images/skilifts/gondola-1.png',
  LiftType.chairlift: 'assets/images/skilifts/chairlift-1.png',
  LiftType.skilift: 'assets/images/skilifts/ski-lift-2.png',
  LiftType.other: 'assets/images/skilifts/gondola-1.png',
};

const Map<CampType, String> kCampCoverImages = {
  CampType.adultSki: 'assets/images/defaultCampImages/skiCamp.jpg',
  CampType.adultSnowboard: 'assets/images/defaultCampImages/snowboardCamp.jpg',
  CampType.adultMixed: 'assets/images/defaultCampImages/skiCamp.jpg',
  CampType.adolescents: 'assets/images/defaultCampImages/adolescentsCamp.jpg',
  CampType.kids: 'assets/images/defaultCampImages/otherCamp.jpeg',
  CampType.skiTouring: 'assets/images/defaultCampImages/skiTourCamp.jpg',
};

const List<LiftDefinition> kPoianaDefaultLifts = [
  LiftDefinition(
    id: 'capra-neagra-a',
    name: 'Capra Neagră (A)',
    code: 'A',
    type: LiftType.cableCar,
    defaultPoints: 6,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 675,
  ),
  LiftDefinition(
    id: 'kanzel-b',
    name: 'Kanzel (B)',
    code: 'B',
    type: LiftType.cableCar,
    defaultPoints: 5,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 675,
  ),
  LiftDefinition(
    id: 'postavaru-express-c',
    name: 'Postăvarul Express (C)',
    code: 'C',
    type: LiftType.gondola,
    defaultPoints: 6,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 650,
  ),
  LiftDefinition(
    id: 'ruia-j',
    name: 'Ruia (J)',
    code: 'J',
    type: LiftType.chairlift,
    defaultPoints: 4,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 410,
  ),
  LiftDefinition(
    id: 'lupului-i',
    name: 'Lupului (I)',
    code: 'I',
    type: LiftType.chairlift,
    defaultPoints: 3,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 290,
  ),
  LiftDefinition(
    id: 'kanzel-e',
    name: 'Kanzel (E)',
    code: 'E',
    type: LiftType.skilift,
    defaultPoints: 2,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 150,
  ),
  LiftDefinition(
    id: 'ruia-f',
    name: 'Ruia (F)',
    code: 'F',
    type: LiftType.skilift,
    defaultPoints: 2,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 160,
  ),
  LiftDefinition(
    id: 'subteleferic-g',
    name: 'Subteleferic (G)',
    code: 'G',
    type: LiftType.skilift,
    defaultPoints: 2,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 120,
  ),
  LiftDefinition(
    id: 'bradul-d',
    name: 'Bradul (D)',
    code: 'D',
    type: LiftType.skilift,
    defaultPoints: 2,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 77,
  ),
  LiftDefinition(
    id: 'stadion-h',
    name: 'Stadion (H)',
    code: 'H',
    type: LiftType.skilift,
    defaultPoints: 1,
    locationName: kPoianaBrasovLocation,
    verticalMeters: 40,
  ),
];
