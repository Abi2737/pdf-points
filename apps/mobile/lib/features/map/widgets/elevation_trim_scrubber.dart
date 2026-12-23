import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/gpx_logic.dart';
import 'elevation_waveform_painter.dart';

/// Audio-trimmer style elevation waveform scrubber with draggable left (Start) and right (End) handles.
/// Displays real GPS elevation profile (meters); gracefully falls back to speed profile (km/h)
/// if browser GPS provided flat 0m altitude so stationary tails remain visually unmistakable.
class ElevationTrimScrubber extends StatefulWidget {
  final List<GpxPoint> points;
  final int startIndex;
  final int endIndex;
  final String speedLabel;
  final void Function(int startIndex, int endIndex) onChanged;

  const ElevationTrimScrubber({
    super.key,
    required this.points,
    required this.startIndex,
    required this.endIndex,
    required this.speedLabel,
    required this.onChanged,
  });

  @override
  State<ElevationTrimScrubber> createState() => _ElevationTrimScrubberState();
}

class _ElevationTrimScrubberState extends State<ElevationTrimScrubber> {
  static const double _handleWidth = 20.0;
  static const double _hitboxWidth = 38.0;
  static const double _scrubberHeight = 86.0;

  double _dragStartFrac = 0;
  double _dragStartDx = 0;

  ({List<double> values, double minVal, double maxVal, bool isElevation})
      _extractSeries() {
    final pts = widget.points;
    final alts = pts.map((p) => p.altitudeM).toList();
    final nonZeroAlts = alts.where((a) => a.isFinite && a != 0).toList();
    if (nonZeroAlts.length >= 2) {
      final minA = nonZeroAlts.reduce(math.min);
      final maxA = nonZeroAlts.reduce(math.max);
      if ((maxA - minA).abs() >= 2.0) {
        return (values: alts, minVal: minA, maxVal: maxA, isElevation: true);
      }
    }

    // Fallback: speed profile (km/h) when flat/no GPS barometer so stationary tails read as 0 bars
    final speeds = <double>[];
    for (int i = 0; i < pts.length; i++) {
      double kmh = pts[i].speedMps * 3.6;
      if (kmh <= 0.1 && i > 0) {
        final dt = pts[i]
                .timestamp
                .difference(pts[i - 1].timestamp)
                .inMilliseconds /
            1000.0;
        if (dt > 0.5) {
          final segM = GpxLogic.haversineMeters(
            pts[i - 1].lat,
            pts[i - 1].lng,
            pts[i].lat,
            pts[i].lng,
          );
          kmh = (segM / dt) * 3.6;
        }
      }
      speeds.add(kmh.clamp(0, 120));
    }
    final maxS = speeds.isEmpty ? 10.0 : math.max(5.0, speeds.reduce(math.max));
    return (values: speeds, minVal: 0.0, maxVal: maxS, isElevation: false);
  }

  int _fracToIndex(double frac, int maxIdx) =>
      (frac.clamp(0.0, 1.0) * maxIdx).round().clamp(0, maxIdx);

  @override
  Widget build(BuildContext context) {
    final maxIdx = math.max(1, widget.points.length - 1);
    final startFrac = (widget.startIndex / maxIdx).clamp(0.0, 1.0);
    final endFrac = (widget.endIndex / maxIdx).clamp(0.0, 1.0);
    final series = _extractSeries();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final usableWidth = math.max(40.0, totalWidth - _handleWidth * 2);
        final leftX = _handleWidth + startFrac * usableWidth;
        final rightX = _handleWidth + endFrac * usableWidth;

        return SizedBox(
          height: _scrubberHeight,
          width: totalWidth,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Waveform + dimmed trimmed overlays + selection top/bottom rails
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    painter: ElevationWaveformPainter(
                      values: series.values,
                      minVal: series.minVal,
                      maxVal: series.maxVal,
                      startFrac: startFrac,
                      endFrac: endFrac,
                      handleWidth: _handleWidth,
                      isDark: isDark,
                    ),
                  ),
                ),
              ),

              // Top-left scale indicator (max elevation or speed fallback)
              Positioned(
                top: 4,
                left: _handleWidth + 6,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xCC0E1719) : Colors.white)
                          .withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      series.isElevation
                          ? '${series.maxVal.round()} m'
                          : '${widget.speedLabel} · ${series.maxVal.round()} km/h',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? const Color(0xFFB5D2D2)
                            : AppTheme.sprucePrimary,
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom-left min elevation label
              if (series.isElevation)
                Positioned(
                  bottom: 4,
                  left: _handleWidth + 6,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: (isDark ? const Color(0xCC0E1719) : Colors.white)
                            .withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${series.minVal.round()} m',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFF9BB4B4)
                              : AppTheme.spruceSeed,
                        ),
                      ),
                    ),
                  ),
                ),

              // Left draggable trim handle (Start)
              Positioned(
                left: (leftX -
                        _handleWidth -
                        (_hitboxWidth - _handleWidth) / 2)
                    .clamp(
                  -(_hitboxWidth - _handleWidth) / 2,
                  totalWidth - _hitboxWidth,
                ),
                top: 0,
                bottom: 0,
                width: _hitboxWidth,
                child: GestureDetector(
                  key: const Key('trim_handle_start'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) {
                    _dragStartFrac = startFrac;
                    _dragStartDx = d.globalPosition.dx;
                  },
                  onHorizontalDragUpdate: (d) {
                    final deltaFrac =
                        (d.globalPosition.dx - _dragStartDx) / usableWidth;
                    final nextIdx =
                        _fracToIndex(_dragStartFrac + deltaFrac, maxIdx)
                            .clamp(0, widget.endIndex - 1);
                    if (nextIdx != widget.startIndex) {
                      widget.onChanged(nextIdx, widget.endIndex);
                    }
                  },
                  child: const Center(
                    child: _AudioTrimHandle(
                      width: _handleWidth,
                      color: AppTheme.sprucePrimary,
                      isLeft: true,
                    ),
                  ),
                ),
              ),

              // Right draggable trim handle (End)
              Positioned(
                left: (rightX - (_hitboxWidth - _handleWidth) / 2).clamp(
                  0.0,
                  totalWidth -
                      _hitboxWidth +
                      (_hitboxWidth - _handleWidth) / 2,
                ),
                top: 0,
                bottom: 0,
                width: _hitboxWidth,
                child: GestureDetector(
                  key: const Key('trim_handle_end'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) {
                    _dragStartFrac = endFrac;
                    _dragStartDx = d.globalPosition.dx;
                  },
                  onHorizontalDragUpdate: (d) {
                    final deltaFrac =
                        (d.globalPosition.dx - _dragStartDx) / usableWidth;
                    final nextIdx =
                        _fracToIndex(_dragStartFrac + deltaFrac, maxIdx)
                            .clamp(widget.startIndex + 1, maxIdx);
                    if (nextIdx != widget.endIndex) {
                      widget.onChanged(widget.startIndex, nextIdx);
                    }
                  },
                  child: const Center(
                    child: _AudioTrimHandle(
                      width: _handleWidth,
                      color: AppTheme.crimson,
                      isLeft: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AudioTrimHandle extends StatelessWidget {
  final double width;
  final Color color;
  final bool isLeft;

  const _AudioTrimHandle({
    required this.width,
    required this.color,
    required this.isLeft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: double.infinity,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.horizontal(
          left: isLeft ? const Radius.circular(10) : const Radius.circular(3),
          right: isLeft ? const Radius.circular(3) : const Radius.circular(10),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 2,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 3),
            Container(
              width: 2,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
