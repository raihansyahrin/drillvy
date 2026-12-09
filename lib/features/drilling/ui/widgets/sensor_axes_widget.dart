import 'dart:math' as math;

import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SensorAxesWidget extends StatelessWidget {
  const SensorAxesWidget({
    super.key,
    required this.unit,
    this.title = '',
    this.scale = 10.0,
    this.reading,
  });

  final String title;
  final String unit;
  final double scale;
  final SensorReadingModel? reading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final current = reading;
    final spokenUnit = unit == 'm/s²'
        ? l10n.sensorUnitMps2
        : l10n.sensorUnitRadPerSec;
    final semanticLabel = current == null
        ? '$title $spokenUnit'.trim()
        : l10n.sensorCardSemantics(
            title,
            current.x.toStringAsFixed(2),
            current.y.toStringAsFixed(2),
            current.z.toStringAsFixed(2),
            spokenUnit,
          );

    final isAccel = unit == 'm/s²';
    final caption = l10n.sensorAverageCaption;
    // Tilt (acos of z/|v|) only makes sense for accelerometer gravity.
    final tiltText = current == null || !isAccel
        ? null
        : l10n.sensorTiltLabel(
            NumberFormat(
              '0.0',
              l10n.localeName,
            ).format(tiltDegrees(current.x, current.y, current.z)),
          );
    final total = current == null
        ? null
        : vectorTotal(current.x, current.y, current.z);
    final totalText = total == null
        ? null
        : l10n.sensorTotalSemantics(total.toStringAsFixed(3));

    return Semantics(
      label: [semanticLabel, ?totalText, ?tiltText].join(', '),
      excludeSemantics: true,
      child: isAccel
          ? _AccelLayout(
              current: current,
              scale: scale,
              unit: unit,
              tokens: tokens,
              caption: caption,
              tiltText: tiltText,
              total: total,
            )
          : _GyroLayout(
              current: current,
              scale: scale,
              unit: unit,
              tokens: tokens,
              caption: caption,
              total: total,
            ),
    );
  }
}

/// Accelerometer: bubble level for tilt, then X / Y / Z rows with a bar each.
class _AccelLayout extends StatelessWidget {
  const _AccelLayout({
    required this.current,
    required this.scale,
    required this.unit,
    required this.tokens,
    required this.caption,
    required this.tiltText,
    required this.total,
  });

  final SensorReadingModel? current;
  final double scale;
  final String unit;
  final AppTokens tokens;
  final String caption;
  final String? tiltText;
  final double? total;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RepaintBoundary(
              child: SizedBox.square(
                dimension: 96,
                child: CustomPaint(
                  painter: BubbleLevelPainter(
                    x: current?.x,
                    y: current?.y,
                    ringColor: tokens.hairline,
                    tickColor: tokens.textSecondary,
                    bubbleColor: tokens.textSecondary,
                    levelColor: tokens.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AxisCell(
                    axis: 'X',
                    value: current?.x,
                    scale: scale,
                    tokens: tokens,
                    color: tokens.axisX,
                  ),
                  const SizedBox(height: AppTokens.space16),
                  _AxisCell(
                    axis: 'Y',
                    value: current?.y,
                    scale: scale,
                    tokens: tokens,
                    color: tokens.axisY,
                  ),
                  const SizedBox(height: AppTokens.space16),
                  _AxisCell(
                    axis: 'Z',
                    value: current?.z,
                    scale: scale,
                    tokens: tokens,
                    color: tokens.axisZ,
                  ),
                  const SizedBox(height: AppTokens.space16),
                  _TotalRow(total: total, tokens: tokens),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(unit, style: TextStyle(fontSize: 12, color: tokens.textSecondary)),
        const SizedBox(height: 4),
        Text(
          caption,
          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
        ),
        if (tiltText != null)
          Text(
            tiltText!,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
      ],
    );
  }
}

/// Gyroscope: three centered bars with one scale line under them.
class _GyroLayout extends StatelessWidget {
  const _GyroLayout({
    required this.current,
    required this.scale,
    required this.unit,
    required this.tokens,
    required this.caption,
    required this.total,
  });

  final SensorReadingModel? current;
  final double scale;
  final String unit;
  final AppTokens tokens;
  final String caption;
  final double? total;

  @override
  Widget build(BuildContext context) {
    final tickStyle = TextStyle(fontSize: 12, color: tokens.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _AxisCell(
                axis: 'X',
                value: current?.x,
                scale: scale,
                tokens: tokens,
                color: tokens.axisX,
                barHeight: 8,
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            Expanded(
              child: _AxisCell(
                axis: 'Y',
                value: current?.y,
                scale: scale,
                tokens: tokens,
                color: tokens.axisY,
                barHeight: 8,
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            Expanded(
              child: _AxisCell(
                axis: 'Z',
                value: current?.z,
                scale: scale,
                tokens: tokens,
                color: tokens.axisZ,
                barHeight: 8,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        _TotalRow(total: total, tokens: tokens),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: Text(
            '-${scale.toInt()}  0  +${scale.toInt()} $unit',
            style: tickStyle,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
        ),
      ],
    );
  }
}

/// Maps a 2-axis reading (m/s2) to a bubble offset from the ring center.
/// Full scale is 3 m/s2. The offset is clamped to [radius].
Offset bubbleOffset(double x, double y, double radius) {
  const fullScale = 3.0;
  final dx = x / fullScale * radius;
  final dy = -y / fullScale * radius;
  final length = math.sqrt(dx * dx + dy * dy);
  if (length <= radius || length == 0) return Offset(dx, dy);
  return Offset(dx / length * radius, dy / length * radius);
}

/// Length of the 3-axis vector.
double vectorTotal(double x, double y, double z) =>
    math.sqrt(x * x + y * y + z * z);

/// Tilt from vertical in degrees, from the three axes (m/s2).
double tiltDegrees(double x, double y, double z) {
  final g = math.sqrt(x * x + y * y + z * z);
  if (g == 0) return 0;
  return math.acos((z / g).clamp(-1.0, 1.0)) * 180 / math.pi;
}

class BubbleLevelPainter extends CustomPainter {
  const BubbleLevelPainter({
    required this.x,
    required this.y,
    required this.ringColor,
    required this.tickColor,
    required this.bubbleColor,
    required this.levelColor,
  });

  final double? x;
  final double? y;
  final Color ringColor;
  final Color tickColor;
  final Color bubbleColor;
  final Color levelColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ringColor,
    );
    final cross = Paint()
      ..strokeWidth = 1
      ..color = tickColor.withValues(alpha: 0.35);
    canvas.drawLine(
      center.translate(-radius, 0),
      center.translate(radius, 0),
      cross,
    );
    canvas.drawLine(
      center.translate(0, -radius),
      center.translate(0, radius),
      cross,
    );
    canvas.drawCircle(
      center,
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = tickColor,
    );

    final reading = x == null || y == null ? null : (x: x!, y: y!);
    if (reading == null) return;
    final offset = bubbleOffset(reading.x, reading.y, radius - 10);
    final nearCenter =
        math.sqrt(reading.x * reading.x + reading.y * reading.y) < 0.3;
    canvas.drawCircle(
      center + offset,
      9,
      Paint()..color = nearCenter ? levelColor : bubbleColor,
    );
  }

  @override
  bool shouldRepaint(covariant BubbleLevelPainter oldDelegate) =>
      x != oldDelegate.x ||
      y != oldDelegate.y ||
      ringColor != oldDelegate.ringColor ||
      tickColor != oldDelegate.tickColor ||
      bubbleColor != oldDelegate.bubbleColor ||
      levelColor != oldDelegate.levelColor;
}

class _AxisCell extends StatelessWidget {
  const _AxisCell({
    required this.axis,
    required this.value,
    required this.scale,
    required this.tokens,
    required this.color,
    this.barHeight = 6,
  });

  final String axis;
  final double? value;
  final double scale;
  final AppTokens tokens;
  final Color color;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    // En dash (U+2013) marks a value not captured yet.
    final text = value == null ? '–' : value!.toStringAsFixed(3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              key: ValueKey('axis-dot-$axis'),
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 16,
              child: Text(
                axis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: value == null
                        ? tokens.textSecondary
                        : tokens.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        DivergingAxisBar(
          value: value,
          scale: scale,
          height: barHeight,
          trackColor: tokens.hairline,
          positiveColor: color,
          negativeColor: color,
          tickColor: tokens.textSecondary.withValues(alpha: 0.6),
        ),
      ],
    );
  }
}

/// Neutral "Total" row: length of the x/y/z vector, no bar.
class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total, required this.tokens});

  final double? total;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 30),
            child: Text(
              l10n.sensorTotalLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: tokens.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppTokens.space12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              total == null ? '–' : total!.toStringAsFixed(3),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: total == null
                    ? tokens.textSecondary
                    : tokens.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class DivergingAxisBar extends StatelessWidget {
  const DivergingAxisBar({
    super.key,
    required this.value,
    required this.scale,
    this.height = 6,
    required this.trackColor,
    required this.positiveColor,
    required this.negativeColor,
    required this.tickColor,
  });

  final double? value;
  final double scale;
  final double height;
  final Color trackColor;
  final Color positiveColor;
  final Color negativeColor;
  final Color tickColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _DivergingBarPainter(
          value: value,
          scale: scale,
          trackColor: trackColor,
          positiveColor: positiveColor,
          negativeColor: negativeColor,
          tickColor: tickColor,
        ),
      ),
    );
  }
}

class _DivergingBarPainter extends CustomPainter {
  const _DivergingBarPainter({
    required this.value,
    required this.scale,
    required this.trackColor,
    required this.positiveColor,
    required this.negativeColor,
    required this.tickColor,
  });

  final double? value;
  final double scale;
  final Color trackColor;
  final Color positiveColor;
  final Color negativeColor;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final trackRect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(trackRect, radius),
      Paint()..color = trackColor,
    );

    final half = size.width / 2;
    final reading = value;
    if (reading != null && reading != 0) {
      final fraction = (reading.abs() / scale).clamp(0.0, 1.0);
      final fillWidth = half * fraction;
      final fillRect = reading > 0
          ? Rect.fromLTWH(half, 0, fillWidth, size.height)
          : Rect.fromLTWH(half - fillWidth, 0, fillWidth, size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect, radius),
        Paint()..color = reading > 0 ? positiveColor : negativeColor,
      );
    }

    canvas.drawRect(
      Rect.fromLTWH(half - 1, 0, 2, size.height),
      Paint()..color = tickColor,
    );
  }

  @override
  bool shouldRepaint(covariant _DivergingBarPainter oldDelegate) =>
      value != oldDelegate.value ||
      scale != oldDelegate.scale ||
      trackColor != oldDelegate.trackColor ||
      positiveColor != oldDelegate.positiveColor ||
      negativeColor != oldDelegate.negativeColor ||
      tickColor != oldDelegate.tickColor;
}
