import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/logic/poiana_tile_math.dart';
import '../services/map/offline_map_cache_service.dart';

class OfflineMapState {
  final OfflineMapCacheStats stats;
  final bool isLoadingStats;
  final bool isDownloading;
  final int downloadCompleted;
  final int downloadTotal;
  final String? errorMessage;

  const OfflineMapState({
    this.stats = const OfflineMapCacheStats(),
    this.isLoadingStats = false,
    this.isDownloading = false,
    this.downloadCompleted = 0,
    this.downloadTotal = 0,
    this.errorMessage,
  });

  double get downloadFraction => downloadTotal <= 0
      ? 0
      : (downloadCompleted / downloadTotal).clamp(0.0, 1.0);

  OfflineMapState copyWith({
    OfflineMapCacheStats? stats,
    bool? isLoadingStats,
    bool? isDownloading,
    int? downloadCompleted,
    int? downloadTotal,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OfflineMapState(
      stats: stats ?? this.stats,
      isLoadingStats: isLoadingStats ?? this.isLoadingStats,
      isDownloading: isDownloading ?? this.isDownloading,
      downloadCompleted: downloadCompleted ?? this.downloadCompleted,
      downloadTotal: downloadTotal ?? this.downloadTotal,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final offlineMapCacheServiceProvider = Provider<OfflineMapCacheService>(
  (ref) => OfflineMapCacheService(),
);

class OfflineMapController extends StateNotifier<OfflineMapState> {
  final OfflineMapCacheService _service;
  bool _cancelRequested = false;

  OfflineMapController(this._service) : super(const OfflineMapState()) {
    refreshStats();
  }

  Future<void> refreshStats() async {
    if (!mounted) return;
    state = state.copyWith(isLoadingStats: true, clearError: true);
    try {
      final stats = await _service.inspectStats();
      if (!mounted) return;
      state = state.copyWith(stats: stats, isLoadingStats: false);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        stats: OfflineMapCacheStats(isSupported: _service.isSupported),
        isLoadingStats: false,
      );
    }
  }

  Future<OfflineMapCacheStats?> downloadPoianaMap() async {
    if (state.isDownloading || !_service.isSupported) return null;
    _cancelRequested = false;
    final expectedTotal = PoianaTileMath.enumeratePoianaTiles().length;
    state = state.copyWith(
      isDownloading: true,
      downloadCompleted: 0,
      downloadTotal: expectedTotal,
      clearError: true,
    );

    try {
      final updated = await _service.downloadPoianaRegion(
        onProgress: (completed, total) {
          if (!mounted) return;
          if (completed == total || completed % 5 == 0 || completed == 1) {
            state = state.copyWith(
              downloadCompleted: completed,
              downloadTotal: total,
            );
          }
        },
        isCancelled: () => _cancelRequested,
      );
      if (!mounted) return updated;
      state = state.copyWith(
        stats: updated,
        isDownloading: false,
        downloadCompleted: updated.cachedTiles,
        downloadTotal: updated.totalExpectedTiles,
      );
      return updated;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isDownloading: false,
        errorMessage: '$e',
      );
      return null;
    }
  }

  void cancelDownload() {
    _cancelRequested = true;
  }

  Future<void> clearCache() async {
    if (state.isDownloading) {
      _cancelRequested = true;
    }
    try {
      final cleared = await _service.clearCache();
      if (!mounted) return;
      state = state.copyWith(
        stats: cleared,
        isDownloading: false,
        downloadCompleted: 0,
        clearError: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(errorMessage: '$e');
    }
  }
}

final offlineMapControllerProvider =
    StateNotifierProvider<OfflineMapController, OfflineMapState>((ref) {
  return OfflineMapController(ref.watch(offlineMapCacheServiceProvider));
});
