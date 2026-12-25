import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_core_ui/flutter_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_points/core/providers/app_providers.dart';
import 'package:pdf_points/core/providers/map_style_providers.dart';
import 'package:pdf_points/core/providers/tracking_controller.dart';
import 'package:pdf_points/core/services/tracking/gpx_draft_storage.dart';
import 'package:pdf_points/core/utils/gpx_file_share_helper.dart';
import 'package:pdf_points/data/demo/demo_store.dart';
import 'package:pdf_points/data/demo/demo_tracking_alert_repository.dart';
import 'package:pdf_points/domain/logic/gpx_logic.dart';
import 'package:pdf_points/domain/models/tracking_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app_helpers.dart';

void main() {
  group('GpxDraftStorage multi-draft & legacy migration', () {
    test('migrates legacy active draft into pendingDrafts and supports multiple drafts + point cache', () async {
      final t0 = DateTime.utc(2026, 12, 25, 10, 0);
      final pts = [
        GpxPoint(lat: 45.570, lng: 25.560, altitudeM: 1700, timestamp: t0),
        GpxPoint(
          lat: 45.580,
          lng: 25.555,
          altitudeM: 1300,
          timestamp: t0.add(const Duration(minutes: 5)),
        ),
      ];
      SharedPreferences.setMockInitialValues({
        'pdf_points_active_gpx_draft_v1': jsonEncode({
          'startedAt': t0.toIso8601String(),
          'points': pts.map((p) => p.toJson()).toList(),
        }),
      });

      const storage = GpxDraftStorage();
      final loaded = await storage.loadLocalData();
      expect(loaded.pendingDrafts.length, 1);
      expect(loaded.pendingDrafts.first.points.length, 2);

      // Add a second draft without overwriting the first
      final t1 = t0.add(const Duration(hours: 1));
      final secondDraft = GpxDraftForTrim(
        id: 'draft-2',
        points: [
          GpxPoint(lat: 45.572, lng: 25.558, altitudeM: 1650, timestamp: t1),
          GpxPoint(
            lat: 45.588,
            lng: 25.552,
            altitudeM: 1050,
            timestamp: t1.add(const Duration(minutes: 8)),
          ),
        ],
        startedAt: t1,
        endedAt: t1.add(const Duration(minutes: 8)),
        suggestion: const GpxTrimSuggestion(
          startIndex: 0,
          endIndex: 1,
        ),
      );
      await storage.persistPendingDrafts([secondDraft, ...loaded.pendingDrafts]);
      final reloaded = await storage.loadLocalData();
      expect(reloaded.pendingDrafts.length, 2);

      // Full-resolution point cache for Re-Trim
      await storage.cacheTrackPoints('track-1', pts);
      final cached = await storage.loadCachedTrackPoints('track-1');
      expect(cached, isNotNull);
      expect(cached!.length, 2);
      await storage.removeCachedTrackPoints('track-1');
      expect(await storage.loadCachedTrackPoints('track-1'), isNull);
    });
  });

  testWidgets(
    'GpxTrimSheet Back guard -> Keep as draft -> visible on Map & Settings My GPX Tracks -> Resume, Save, Re-Trim & Delete',
    (tester) async {
      configureTestViewport(tester);

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      // Go straight to Map (Solo mode) -> record simulated GPX -> Stop
      await tester.tap(find.text('Hartă'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pumpAndSettle();

      // Trim modal opens -> press Close/Back -> Back guard dialog appears
      expect(find.byKey(const Key('gpx_elevation_trim_scrubber')), findsOneWidget);
      await tester.tap(find.byKey(const Key('gpx_trim_close_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gpx_back_continue_btn')), findsOneWidget);
      expect(find.byKey(const Key('gpx_back_keep_draft_btn')), findsOneWidget);

      // Tap Continue editing -> stays on Trim sheet
      await tester.tap(find.byKey(const Key('gpx_back_continue_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gpx_elevation_trim_scrubber')), findsOneWidget);

      // Press Close/Back again -> Keep as draft -> closes safely, banner visible immediately!
      await tester.tap(find.byKey(const Key('gpx_trim_close_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gpx_back_keep_draft_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gpx_elevation_trim_scrubber')), findsNothing);
      expect(find.byKey(const Key('recovered_gpx_banner')), findsOneWidget);

      // Open Map GPX Tracks sheet -> draft is listed under Unsaved drafts
      await tester.tap(find.byKey(const Key('open_gpx_tracks_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Draft-uri nesalvate (1)'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Switch to Settings -> My GPX Tracks row shows amber draft badge -> open screen
      await tester.tap(find.text('Setări'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_gpx_history_btn')), findsOneWidget);
      expect(find.byKey(const Key('settings_gpx_drafts_badge')), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_gpx_history_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Traseele mele GPX'), findsOneWidget);
      expect(find.textContaining('Draft-uri nesalvate (1)'), findsOneWidget);

      // Resume draft from Settings -> Save only -> moves to Saved tracks!
      await tester.tap(find.text('Trim & Salvează'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('trim_save_only_btn')));
      await tester.tap(find.byKey(const Key('trim_save_only_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Draft-uri nesalvate'), findsNothing);
      expect(find.textContaining('Trasee salvate (1)'), findsOneWidget);

      // Re-Trim the saved track -> confirm Re-Trim title & save cleanly
      await tester.tap(find.byIcon(Icons.content_cut_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Editează & Re-Trim GPX'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('trim_save_only_btn')));
      await tester.tap(find.byKey(const Key('trim_save_only_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Trasee salvate (1)'), findsOneWidget);

      // Delete saved track -> confirm empty state appears
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_saved_gpx_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Niciun traseu GPX încă'), findsOneWidget);
    },
  );

  testWidgets(
    'GpxTrimSheet surfaces error SnackBar instead of failing silently when repository save throws, and Save & Share completes cleanly',
    (tester) async {
      configureTestViewport(tester);
      final store = LocalDemoStore();
      final failingRepo = _FailingSaveTrackingRepo(store);
      final exportedFiles = <String>[];

      await pumpPdfPointsApp(
        tester,
        overrides: [
          firebaseReadyProvider.overrideWithValue(false),
          isDemoModeProvider.overrideWith((ref) => true),
          demoStoreProvider.overrideWithValue(store),
          trackingAlertRepositoryProvider.overrideWithValue(failingRepo),
          gpxFileExporterProvider.overrideWithValue(({
            required String filename,
            required String xmlContent,
            String? subject,
            String? text,
            bool preferDirectDownload = false,
          }) async {
            expect(xmlContent, contains('<gpx'));
            exportedFiles.add(filename);
            return true;
          }),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          mapTileProviderProvider.overrideWithValue(TransparentTileProvider()),
          vectorMapEnabledProvider.overrideWithValue(false),
          forceSimulatedGpsProvider.overrideWithValue(true),
        ],
      );

      // Select active camp so save goes through TrackingAlertRepository
      await tester.tap(find.byKey(const Key('camp_card_camp-adulti-2027')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_camp_in_group_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hartă'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.byKey(const Key('toggle_gpx_record_btn')));
      await tester.pumpAndSettle();

      // Tap Save & Share while repo throws -> error SnackBar shown, sheet stays open, buttons re-enabled
      await tester.ensureVisible(find.byKey(const Key('trim_save_and_share_btn')));
      await tester.tap(find.byKey(const Key('trim_save_and_share_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Simulated backend failure'), findsOneWidget);
      expect(find.byKey(const Key('trim_save_and_share_btn')), findsOneWidget);

      // Dismiss error SnackBar & allow save to succeed -> Save & Share saves & closes modal cleanly
      AppSnackBar.instance.clear();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      failingRepo.shouldFail = false;
      await tester.tap(find.byKey(const Key('trim_save_and_share_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gpx_elevation_trim_scrubber')), findsNothing);
      expect(store.bundles['camp-adulti-2027']!.gpxTracks.length, 2);
      expect(exportedFiles, hasLength(1));
      expect(exportedFiles.first, endsWith('.gpx'));
    },
  );
}

class _FailingSaveTrackingRepo extends LocalDemoTrackingAlertRepository {
  bool shouldFail = true;

  _FailingSaveTrackingRepo(super.store);

  @override
  Future<void> saveGpxTrack({
    required String campId,
    required GpxTrack track,
    required String gpxXmlContent,
  }) async {
    if (shouldFail) {
      throw StateError('Simulated backend failure');
    }
    return super.saveGpxTrack(
      campId: campId,
      track: track,
      gpxXmlContent: gpxXmlContent,
    );
  }
}
