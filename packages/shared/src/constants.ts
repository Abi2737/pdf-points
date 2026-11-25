import type { CampPricingConfig, LiftDefinition, SeasonCatalog } from './types.js';

export const POIANA_BRASOV_LOCATION_NAME = 'Poiana Brașov';

/**
 * Geofence covering Poiana Brașov resort + Postăvarul ski area.
 * Used by the mobile app to auto-enable / auto-disable location tracking.
 */
export const POIANA_BRASOV_GEOFENCE = {
  center: { lat: 45.5815, lng: 25.5535 },
  radiusMeters: 4200,
} as const;

/** Default Poiana Brașov lift catalog ordered by type & exit elevation. */
export const POIANA_BRASOV_DEFAULT_LIFTS: LiftDefinition[] = [
  {
    id: 'capra-neagra-a',
    name: 'Capra Neagră (A)',
    code: 'A',
    type: 'cable_car',
    defaultPoints: 6,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 675,
    bottomCoords: { lat: 45.5912, lng: 25.5553 },
    topCoords: { lat: 45.5689, lng: 25.5678 },
    active: true,
  },
  {
    id: 'kanzel-b',
    name: 'Kanzel (B)',
    code: 'B',
    type: 'cable_car',
    defaultPoints: 5,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 675,
    bottomCoords: { lat: 45.5919, lng: 25.5517 },
    topCoords: { lat: 45.5701, lng: 25.5632 },
    active: true,
  },
  {
    id: 'postavaru-express-c',
    name: 'Postăvarul Express (C)',
    code: 'C',
    type: 'gondola',
    defaultPoints: 6,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 650,
    bottomCoords: { lat: 45.5931, lng: 25.5469 },
    topCoords: { lat: 45.5718, lng: 25.5612 },
    active: true,
  },
  {
    id: 'ruia-j',
    name: 'Ruia (J)',
    code: 'J',
    type: 'chairlift',
    defaultPoints: 4,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 410,
    active: true,
  },
  {
    id: 'lupului-i',
    name: 'Lupului (I)',
    code: 'I',
    type: 'chairlift',
    defaultPoints: 3,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 290,
    active: true,
  },
  {
    id: 'kanzel-e',
    name: 'Kanzel (E)',
    code: 'E',
    type: 'skilift',
    defaultPoints: 2,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 150,
    active: true,
  },
  {
    id: 'ruia-f',
    name: 'Ruia (F)',
    code: 'F',
    type: 'skilift',
    defaultPoints: 2,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 160,
    active: true,
  },
  {
    id: 'subteleferic-g',
    name: 'Subteleferic (G)',
    code: 'G',
    type: 'skilift',
    defaultPoints: 2,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 120,
    active: true,
  },
  {
    id: 'bradul-d',
    name: 'Bradul (D)',
    code: 'D',
    type: 'skilift',
    defaultPoints: 2,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 77,
    active: true,
  },
  {
    id: 'stadion-h',
    name: 'Stadion (H)',
    code: 'H',
    type: 'skilift',
    defaultPoints: 1,
    locationName: POIANA_BRASOV_LOCATION_NAME,
    verticalMeters: 40,
    active: true,
  },
];

export const DEFAULT_PRICING_2024: CampPricingConfig = {
  officialCardPointsAdult: 240,
  officialCardPriceAdult: 850,
  officialCardPointsChild: 240,
  officialCardPriceChild: 460,
  discountPercent: 20,
  fixedPointPriceAdult: 4.2,
  fixedPointPriceChild: 2.6,
};

export const DEFAULT_SEASON_CATALOG: SeasonCatalog = {
  id: 'season-default',
  name: 'Sezon Poiana Brașov',
  pricing: DEFAULT_PRICING_2024,
  suggestedDeposits: {
    advanced: 400,
    intermediate2: 300,
    intermediate1: 200,
    beginner: 100,
  },
  defaultCarRatePerKm: 1.5,
  defaultKmPerTrip: 36,
  defaultLifts: POIANA_BRASOV_DEFAULT_LIFTS,
};

/** Duplicate lift detection window in milliseconds (3 minutes). */
export const DUPLICATE_LIFT_WINDOW_MS = 3 * 60 * 1000;

/** Low-balance warning threshold on instructor physical cards (points). */
export const DEFAULT_LOW_CARD_POINTS_THRESHOLD = 20;
