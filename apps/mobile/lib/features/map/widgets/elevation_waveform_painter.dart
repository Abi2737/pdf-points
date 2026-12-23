import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Paints an audio-trimmer style vertical elevation (or speed) waveform with
/// dimmed crimson scrims over trimmed tails and selection rails connecting handles.
class ElevationWaveformPainter extends CustomPainter {
  final List<double> values;
  final double minVal;
  final double maxVal;
  final double startFrac;
  final double endFrac;
  final double handleWidth;
  final bool isDark;

  ElevationWaveformPainter({
    required this.values,
    required this.minVal,
    required this.maxVal,
    required this.startFrac,
    required this.endFrac,
    required this.handleWidth,
    required this.isDark,
  });

  double _sampleAt(double t) {
    if (values.isEmpty) return 0;
    if (values.length == 1) return values.first;
    final pos = t.clamp(0.0, 1.0) * (values.length - 1);
    final lo = pos.floor().clamp(0, values.length - 1);
    final hi = pos.ceil().clamp(0, values.length - 1);
    final frac = pos - lo;
    return values[lo] * (1 - frac) + values[hi] * frac;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF122023) : const Color(0xFFEAF1F3);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle horizontal elevation reference lines
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : AppTheme.sprucePrimary)
          .withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (final frac in const [0.25, 0.5, 0.75]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final usableWidth = math.max(10.0, size.width - handleWidth * 2);
    final leftX = handleWidth + startFrac * usableWidth;
    final rightX = handleWidth + endFrac * usableWidth;

    // Draw audio-style vertical elevation waveform bars across the full track width
    const barWidth = 3.2;
    const gap = 1.8;
    const step = barWidth + gap;
    final barCount = math.max(12, (usableWidth / step).floor());
    final span = math.max(0.001, maxVal - minVal);
    final bottomY = size.height - 6.0;
    final maxBarH = size.height - 16.0;

    final keptBarPaint = Paint()..color = AppTheme.sprucePrimary;
    final trimmedBarPaint = Paint()
      ..color = (isDark ? Colors.white : AppTheme.inkDark)
          .withValues(alpha: 0.22);

    final contourPath = Path();
    bool startedContour = false;

    for (int i = 0; i < barCount; i++) {
      final t = barCount == 1 ? 0.0 : i / (barCount - 1);
      final x = handleWidth + t * usableWidth;
      final v = _sampleAt(t);
      final norm = ((v - minVal) / span).clamp(0.0, 1.0);
      final h = maxBarH * (0.12 + 0.88 * norm);
      final topY = bottomY - h;
      final isKept = t >= startFrac - 0.0001 && t <= endFrac + 0.0001;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - barWidth / 2, topY, barWidth, h),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, isKept ? keptBarPaint : trimmedBarPaint);

      if (isKept) {
        if (!startedContour) {
          contourPath.moveTo(x, topY);
          startedContour = true;
        } else {
          contourPath.lineTo(x, topY);
        }
      }
    }

    // Crisp alpine ridge line along top of kept bars
    if (startedContour) {
      final contourPaint = Paint()
        ..color = isDark ? const Color(0xFF7FC0C0) : AppTheme.spruceDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawPath(contourPath, contourPaint);
    }

    // Dimmed crimson-tinted scrim over trimmed-out left & right tails
    final trimScrimPaint = Paint()
      ..color = AppTheme.crimson.withValues(alpha: 0.14);
    if (leftX > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, leftX, size.height), trimScrimPaint);
    }
    if (rightX < size.width) {
      canvas.drawRect(
        Rect.fromLTWH(rightX, 0, size.width - rightX, size.height),
        trimScrimPaint,
      );
    }

    // Top & bottom selection rails connecting left & right trim handles
    final railPaint = Paint()
      ..color = AppTheme.sprucePrimary
      ..strokeWidth = 3.0;
    canvas.drawLine(Offset(leftX, 1.5), Offset(rightX, 1.5), railPaint);
    canvas.drawLine(
      Offset(leftX, size.height - 1.5),
      Offset(rightX, size.height - 1.5),
      railPaint,
    );
  }

  @override
  bool shouldRepaint(covariant ElevationWaveformPainter oldDelegate) {
    return oldDelegate.startFrac != startFrac ||
        oldDelegate.endFrac != endFrac ||
        oldDelegate.values.length != values.length ||
        oldDelegate.isDark != isDark;
  }
}
