import 'dart:math' as math;
import 'dart:ui' as ui;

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

  // ponytail: isometric painter repaints per reading (same rate as the stream).
  // Set false to fall back to the 2D bubble if frame p99 is above 20 ms.
  static const bool kPseudo3d = true;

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
    final averageCaption = l10n.sensorAverageCaption;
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
              axesCaption: l10n.sensorAxesCaption,
              averageCaption: averageCaption,
              tiltText: tiltText,
              total: total,
            )
          : _GyroLayout(
              current: current,
              scale: scale,
              tokens: tokens,
              barsCaption: l10n.sensorGyroCaption(scale.toInt().toString()),
              averageCaption: averageCaption,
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
    required this.axesCaption,
    required this.averageCaption,
    required this.tiltText,
    required this.total,
  });

  final SensorReadingModel? current;
  final double scale;
  final String unit;
  final AppTokens tokens;
  final String axesCaption;
  final String averageCaption;
  final String? tiltText;
  final double? total;

  @override
  Widget build(BuildContext context) {
    // 132 dp picture; 112 dp under 340 dp so the value rows keep their room.
    return LayoutBuilder(
      builder: (context, constraints) =>
          _content(context, constraints.maxWidth < 340 ? 112 : 132),
    );
  }

  Widget _content(BuildContext context, double pictureDim) {
    final fontFamily =
        Theme.of(context).textTheme.bodyMedium?.fontFamily ?? 'PlusJakartaSans';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RepaintBoundary(
              child: SizedBox.square(
                dimension: pictureDim,
                child: CustomPaint(
                  painter: SensorAxesWidget.kPseudo3d
                      ? IsometricAxesPainter(
                          x: current?.x,
                          y: current?.y,
                          z: current?.z,
                          axisX: tokens.axisX,
                          axisY: tokens.axisY,
                          axisZ: tokens.axisZ,
                          tickColor: tokens.textSecondary,
                          arrowColor: tokens.textPrimary,
                          backgroundColor: tokens.cardFill,
                          borderColor: tokens.cardBorder,
                          fontFamily: fontFamily,
                        )
                      // coverage:ignore-start
                      // Dead while kPseudo3d is true; painter has its own test.
                      : BubbleLevelPainter(
                          x: current?.x,
                          y: current?.y,
                          ringColor: tokens.hairline,
                          tickColor: tokens.textSecondary,
                          bubbleColor: tokens.textSecondary,
                          levelColor: tokens.primary,
                        ),
                      // coverage:ignore-end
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
        Text(unit, style: _captionStyle(tokens)),
        Text(axesCaption, style: _captionStyle(tokens)),
        const SizedBox(height: 4),
        Text(averageCaption, style: _captionStyle(tokens)),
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

/// Gyroscope: three centered bars, then one caption that explains the scale.
class _GyroLayout extends StatelessWidget {
  const _GyroLayout({
    required this.current,
    required this.scale,
    required this.tokens,
    required this.barsCaption,
    required this.averageCaption,
    required this.total,
  });

  final SensorReadingModel? current;
  final double scale;
  final AppTokens tokens;
  final String barsCaption;
  final String averageCaption;
  final double? total;

  @override
  Widget build(BuildContext context) {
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
                stacked: true,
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
                stacked: true,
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
                stacked: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        _TotalRow(total: total, tokens: tokens),
        const SizedBox(height: 8),
        Text(barsCaption, style: _captionStyle(tokens)),
        const SizedBox(height: 4),
        Text(averageCaption, style: _captionStyle(tokens)),
      ],
    );
  }
}

/// Caption under a card's bars or picture. Same style in both cards.
TextStyle _captionStyle(AppTokens tokens) =>
    TextStyle(fontSize: 12, color: tokens.textSecondary);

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

/// Value style shared by every axis value and total in a card, so all match.
/// No FittedBox: scaling per cell makes negative values look smaller.
TextStyle _valueStyle(AppTokens tokens, {required bool empty}) => TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.bold,
  letterSpacing: -0.5,
  fontFeatures: const [FontFeature.tabularFigures()],
  color: empty ? tokens.textSecondary : tokens.textPrimary,
);

/// Pseudo-3D gravity view. Isometric, right-handed, Z drawn up on screen.
/// The phone body lies in the X-Y plane with the screen on +Z. The reading
/// is an arrow from the origin to (x, y, z) in m/s2.
const double _isoPad = 14;
const double _isoLabelOffset = 10;
const double _isoLabelRadius = 9;
const double _isoTipRadius = 3;
// m/s2 that spans the full axis length.
const double _isoFullScale = 12;
const double _isoCos30 = 0.8660254;

/// Screen offset of device point (x, y, z), 1 unit = 1 dp, screen y down.
/// X points lower-left, Y lower-right, Z up.
Offset isoProject(double x, double y, double z) =>
    Offset(_isoCos30 * (y - x), 0.5 * (x + y) - z);

final List<Offset> _isoAxisDirs = [
  isoProject(1, 0, 0),
  isoProject(0, 1, 0),
  isoProject(0, 0, 1),
];

/// Where the picture is drawn for a canvas of a given size. Pure, so tests can check it.
class IsoGeometry {
  const IsoGeometry({
    required this.center,
    required this.axisLength,
    required this.scale,
    required this.labels,
    this.tip,
  });

  final Offset center;
  // Length of each positive axis from the origin, in dp.
  final double axisLength;
  // dp per m/s2 for the vector.
  final double scale;
  // Centers of the X, Y, Z letters.
  final List<Offset> labels;
  // Vector tip, null when there is no reading.
  final Offset? tip;
}

IsoGeometry isoGeometry(Size size, double? x, double? y, double? z) {
  final center = size.center(Offset.zero);
  final shortest = size.shortestSide;
  // Letters sit past the tip and must stay inside the padded box.
  final axisLength = math.max(
    0.0,
    math.min(shortest * 0.38, shortest / 2 - _isoPad - _isoLabelOffset),
  );
  final labels = [
    for (final d in _isoAxisDirs) center + d * (axisLength + _isoLabelOffset),
  ];
  final baseScale = axisLength / _isoFullScale;
  if (x == null || y == null || z == null) {
    return IsoGeometry(
      center: center,
      axisLength: axisLength,
      scale: baseScale,
      labels: labels,
    );
  }
  // Every stair and guide point must stay inside the axes, short of the dot.
  final reach = [
    isoProject(x, 0, 0),
    isoProject(0, y, 0),
    isoProject(0, 0, z),
    isoProject(x, y, 0),
    isoProject(x, 0, z),
    isoProject(0, y, z),
    isoProject(x, y, z),
  ].map((p) => p.distance).reduce((a, b) => math.max(a, b));
  final fit = reach == 0
      ? double.infinity
      : (axisLength - _isoTipRadius) / reach;
  final scale = math.min(baseScale, fit);
  return IsoGeometry(
    center: center,
    axisLength: axisLength,
    scale: scale,
    labels: labels,
    tip: center + isoProject(x, y, z) * scale,
  );
}

/// Isometric picture of the phone axes and the acceleration vector.
/// Drawn only when x, y or z changes (see shouldRepaint).
class IsometricAxesPainter extends CustomPainter {
  const IsometricAxesPainter({
    required this.x,
    required this.y,
    required this.z,
    required this.axisX,
    required this.axisY,
    required this.axisZ,
    required this.tickColor,
    required this.arrowColor,
    required this.backgroundColor,
    required this.borderColor,
    this.fontFamily = 'PlusJakartaSans',
  });

  final double? x;
  final double? y;
  final double? z;
  // App font, so the X/Y/Z letters are real glyphs (tests default to Ahem).
  final String fontFamily;
  final Color axisX;
  final Color axisY;
  final Color axisZ;
  final Color tickColor;
  final Color arrowColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final g = isoGeometry(size, x, y, z);
    final c = g.center;
    final len = g.axisLength;
    final colors = [axisX, axisY, axisZ];

    // Phone body: thin slab in the X-Y plane, screen on the +Z face.
    final hx = 0.3 * len;
    final hy = 0.6 * len;
    final t = 0.06 * len;
    final body = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeJoin = StrokeJoin.round
      ..color = borderColor;
    for (final zz in [t, -t]) {
      canvas.drawPath(
        Path()..addPolygon([
          c + isoProject(-hx, -hy, zz),
          c + isoProject(hx, -hy, zz),
          c + isoProject(hx, hy, zz),
          c + isoProject(-hx, hy, zz),
        ], true),
        body,
      );
    }

    // Negative halves dashed, positive halves solid with an arrow head.
    final dashed = Paint()
      ..strokeWidth = 1
      ..color = tickColor.withValues(alpha: 0.5);
    for (var i = 0; i < 3; i++) {
      final d = _isoAxisDirs[i];
      _drawDashed(canvas, c, c - d * len, dashed);
      canvas.drawLine(
        c,
        c + d * len,
        Paint()
          ..strokeWidth = 2
          ..color = colors[i],
      );
      final tip = c + d * len;
      final base = tip - d * 6;
      final side = Offset(-d.dy, d.dx) * 3;
      canvas.drawPath(
        Path()..addPolygon([tip, base + side, base - side], true),
        Paint()..color = colors[i],
      );
    }

    // Reading: stair path X, then Y, then Z, with guides and the main arrow.
    final vx = x;
    final vy = y;
    final vz = z;
    final tip = g.tip;
    if (vx != null && vy != null && vz != null && tip != null) {
      Offset p(double a, double b, double cc) =>
          c + isoProject(a, b, cc) * g.scale;
      void seg(Offset a, Offset b, Color color) => canvas.drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = 3
          ..color = color,
      );
      seg(c, p(vx, 0, 0), axisX);
      seg(p(vx, 0, 0), p(vx, vy, 0), axisY);
      seg(p(vx, vy, 0), tip, axisZ);
      final guide = Paint()
        ..strokeWidth = 1
        ..color = tickColor.withValues(alpha: 0.6);
      for (final q in [p(vx, vy, 0), p(vx, 0, vz), p(0, vy, vz)]) {
        _drawDashed(canvas, tip, q, guide);
      }
      canvas.drawLine(
        c,
        tip,
        Paint()
          ..strokeWidth = 2.5
          ..color = arrowColor,
      );
      canvas.drawCircle(tip, _isoTipRadius, Paint()..color = arrowColor);
    }

    // Letters last, each on a card-colored disc so no line crosses them.
    const names = ['X', 'Y', 'Z'];
    final disc = Paint()..color = backgroundColor;
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(g.labels[i], _isoLabelRadius, disc);
      final letter = TextPainter(
        text: TextSpan(
          text: names[i],
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: colors[i],
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      letter.paint(
        canvas,
        g.labels[i] - Offset(letter.width / 2, letter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant IsometricAxesPainter oldDelegate) =>
      x != oldDelegate.x ||
      y != oldDelegate.y ||
      z != oldDelegate.z ||
      axisX != oldDelegate.axisX ||
      axisY != oldDelegate.axisY ||
      axisZ != oldDelegate.axisZ ||
      tickColor != oldDelegate.tickColor ||
      arrowColor != oldDelegate.arrowColor ||
      backgroundColor != oldDelegate.backgroundColor ||
      borderColor != oldDelegate.borderColor ||
      fontFamily != oldDelegate.fontFamily;
}

void _drawDashed(Canvas canvas, Offset a, Offset b, Paint paint) {
  const dash = 3.0;
  final total = (b - a).distance;
  if (total == 0) return;
  final u = (b - a) / total;
  for (var t = 0.0; t < total; t += dash * 2) {
    canvas.drawLine(a + u * t, a + u * math.min(t + dash, total), paint);
  }
}

class _AxisCell extends StatelessWidget {
  const _AxisCell({
    required this.axis,
    required this.value,
    required this.scale,
    required this.tokens,
    required this.color,
    this.barHeight = 6,
    this.stacked = false,
  });

  final String axis;
  final double? value;
  final double scale;
  final AppTokens tokens;
  final Color color;
  final double barHeight;
  // Stacked puts the value on its own line, for narrow cells.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    // En dash (U+2013) marks a value not captured yet.
    final text = value == null ? '–' : value!.toStringAsFixed(3);
    final header = Row(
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
      ],
    );
    // ponytail: no overflow room left at 320 dp; ellipsis is the only cut.
    final valueText = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _valueStyle(tokens, empty: value == null),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stacked) ...[
          header,
          const SizedBox(height: 2),
          valueText,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              header,
              const SizedBox(width: AppTokens.space12),
              Expanded(child: valueText),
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
          child: Text(
            total == null ? '–' : total!.toStringAsFixed(3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _valueStyle(tokens, empty: total == null),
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
