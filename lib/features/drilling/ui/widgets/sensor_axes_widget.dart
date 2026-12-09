import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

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

    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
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
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AxisCell(
                  axis: 'Y',
                  value: current?.y,
                  scale: scale,
                  tokens: tokens,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AxisCell(
                  axis: 'Z',
                  value: current?.z,
                  scale: scale,
                  tokens: tokens,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            unit,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _AxisCell extends StatelessWidget {
  const _AxisCell({
    required this.axis,
    required this.value,
    required this.scale,
    required this.tokens,
  });

  final String axis;
  final double? value;
  final double scale;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final text = value == null ? '-' : value!.toStringAsFixed(3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          axis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: value == null ? tokens.textSecondary : tokens.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        DivergingAxisBar(
          value: value,
          scale: scale,
          trackColor: tokens.hairline,
          positiveColor: tokens.primary,
          negativeColor: tokens.textSecondary,
          tickColor: tokens.textSecondary.withValues(alpha: 0.6),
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
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 6,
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
