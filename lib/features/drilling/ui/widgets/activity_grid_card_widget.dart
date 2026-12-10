import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/models/sensor_reading_model.dart';
import 'photo_picker_widget.dart';
import 'work_status_pill_widget.dart';

/// Compact card for the two-column grid: photo with a status overlay, hole
/// ID, date and the last saved sensor readings. Height follows the content.
class ActivityGridCardWidget extends StatelessWidget {
  const ActivityGridCardWidget({
    required this.activity,
    required this.onTap,
    super.key,
  });

  final DrillingActivityModel activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final workStatus = activity.workStatus;
    final date = activity.activityDate;

    return RepaintBoundary(
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppTokens.space12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GridPhoto(
              photoPath: activity.photoPath,
              emptyText: l10n.emptyPhoto,
              tokens: tokens,
              workStatus: workStatus,
              statusLabel: workStatus == WorkStatus.complete
                  ? l10n.statusComplete
                  : l10n.statusNotComplete,
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              activity.holeId,
              key: const ValueKey('grid-hole-id'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
            if (date != null) ...[
              const SizedBox(height: AppTokens.space4),
              // One line, same format as the list card. Shrinks, never wraps.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppDateFormat.date(date, l10n.localeName),
                  key: const ValueKey('grid-date'),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(fontSize: 14, color: tokens.textSecondary),
                ),
              ),
            ],
            const _SectionDivider(),
            _SensorPair(
              accelerometerLabel: l10n.accelerometer,
              accelerometer: activity.accelerometer,
              gyroscopeLabel: l10n.gyroscope,
              gyroscope: activity.gyroscope,
            ),
          ],
        ),
      ),
    );
  }
}

/// Largest shared size of the X, Y, Z cells. Labels stay at this size.
const double _kTextSize = 12;

/// Smallest shared cell size. Below this the cells wrap onto a second line.
const double _kMinTextSize = 9;

/// Gap between an axis letter and its value.
const double _kCellGap = 4;

/// Clear space on each side of a cell, so values never touch a hairline.
const double _kCellPad = 6;

/// Above this text scale the X, Y, Z cells wrap and dividers are hidden.
const double _kWrapTextScale = 1.5;

/// Full-width 1 dp hairline with 8 dp above and below.
class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
    child: Divider(height: 1, thickness: 1, color: context.tokens.hairline),
  );
}

/// 1 dp vertical hairline between two axis cells. The cells add the space.
class _VerticalHairline extends StatelessWidget {
  const _VerticalHairline();

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('grid-vertical-divider'),
    width: 1,
    color: context.tokens.hairline,
  );
}

class _GridPhoto extends StatelessWidget {
  const _GridPhoto({
    required this.photoPath,
    required this.emptyText,
    required this.tokens,
    required this.workStatus,
    required this.statusLabel,
  });

  final String? photoPath;
  final String emptyText;
  final AppTokens tokens;
  final WorkStatus? workStatus;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    // Same empty copy and icon as the detail page.
    final placeholder = ColoredBox(
      color: tokens.fieldFill,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: EmptyStateRow(icon: AppIcons.mediaImage, text: emptyText),
        ),
      ),
    );
    final path = photoPath;
    final status = workStatus;
    return AspectRatio(
      key: const ValueKey('grid-photo'),
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              path == null
                  ? placeholder
                  : Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      // Grid photos are about 2x a 160 dp column at most.
                      cacheWidth: 320,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
              if (status != null)
                Positioned(
                  top: AppTokens.space8,
                  left: AppTokens.space8,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.85,
                    ),
                    // Solid card-coloured backing keeps the tinted pill
                    // readable on any photo. The pill itself is the list one.
                    child: Semantics(
                      label: statusLabel,
                      excludeSemantics: true,
                      child: DecoratedBox(
                        key: const ValueKey('grid-status-pill'),
                        decoration: BoxDecoration(
                          color: tokens.cardFill,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusPill,
                          ),
                        ),
                        child: WorkStatusPillWidget(status: status),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Both sensor blocks. One font size is picked for all six cells, so every
/// number matches. A 12 dp gap keeps the two blocks apart.
class _SensorPair extends StatelessWidget {
  const _SensorPair({
    required this.accelerometerLabel,
    required this.accelerometer,
    required this.gyroscopeLabel,
    required this.gyroscope,
  });

  final String accelerometerLabel;
  final SensorReadingModel? accelerometer;
  final String gyroscopeLabel;
  final SensorReadingModel? gyroscope;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    return LayoutBuilder(
      builder: (context, box) {
        final fit = fitAxisTextSize(
          maxWidth: box.maxWidth,
          cells: [..._axisCells(accelerometer), ..._axisCells(gyroscope)],
          base: base,
          scaler: scaler,
        );
        // No size fits at 9 sp: wrap instead of cutting any value.
        final wrap = fit == null || scaler.scale(1) > _kWrapTextScale;
        final size = fit ?? _kMinTextSize;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MiniSensor(
              label: accelerometerLabel,
              reading: accelerometer,
              textSize: size,
              wrap: wrap,
            ),
            const SizedBox(height: 12),
            _MiniSensor(
              label: gyroscopeLabel,
              reading: gyroscope,
              textSize: size,
              wrap: wrap,
            ),
          ],
        );
      },
    );
  }
}

/// Largest shared cell size from 12 sp down to 9 sp, in 0.5 sp steps, at
/// which every cell fits one of three equal slots beside two 1 dp dividers.
/// Null when even 9 sp does not fit. Measures with the same font as the
/// cells, so the check and the paint agree.
double? fitAxisTextSize({
  required double maxWidth,
  required List<(String axis, String text)> cells,
  required TextStyle base,
  required TextScaler scaler,
}) {
  for (var size = _kTextSize; size >= _kMinTextSize; size -= 0.5) {
    final widest = cells.fold<double>(
      0,
      (widest, c) =>
          math.max(widest, _cellWidth(c.$1, c.$2, base, size, scaler)),
    );
    if (3 * widest + 2 <= maxWidth) return size;
  }
  return null;
}

List<(String, String)> _axisCells(SensorReadingModel? r) => [
  ('X', _axisText(r?.x)),
  ('Y', _axisText(r?.y)),
  ('Z', _axisText(r?.z)),
];

/// One decimal place. En dash when the axis was not captured.
String _axisText(double? value) =>
    value == null ? '–' : value.toStringAsFixed(1);

/// Natural width of one axis cell. Same weights, gap and padding as
/// _AxisCell.
double _cellWidth(
  String axis,
  String text,
  TextStyle base,
  double size,
  TextScaler scaler,
) =>
    _measure(
      axis,
      base.merge(TextStyle(fontSize: size, fontWeight: FontWeight.bold)),
      scaler,
    ) +
    _kCellGap +
    _measure(
      text,
      base.merge(
        TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      scaler,
    ) +
    2 * _kCellPad;

double _measure(String text, TextStyle style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Static readout of one sensor's last saved x, y, z. No live stream.
/// X, Y, Z sit side by side with hairlines between them. When [wrap] is
/// set they wrap instead and the hairlines are hidden.
class _MiniSensor extends StatelessWidget {
  const _MiniSensor({
    required this.label,
    required this.reading,
    required this.textSize,
    required this.wrap,
  });

  final String label;
  final SensorReadingModel? reading;
  final double textSize;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final r = reading;
    final cells = [
      _AxisCell(
        axis: 'X',
        color: tokens.axisX,
        textSize: textSize,
        value: r?.x,
      ),
      _AxisCell(
        axis: 'Y',
        color: tokens.axisY,
        textSize: textSize,
        value: r?.y,
      ),
      _AxisCell(
        axis: 'Z',
        color: tokens.axisZ,
        textSize: textSize,
        value: r?.z,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: _kTextSize, color: tokens.textSecondary),
        ),
        const SizedBox(height: 2),
        if (wrap)
          Wrap(runSpacing: AppTokens.space4, children: cells)
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cells.length; i++) ...[
                  if (i > 0) const _VerticalHairline(),
                  Expanded(child: Center(child: cells[i])),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Coloured axis letter followed by its value, with clear space on each
/// side. The value is never shrunk or cut: the shared size was fitted first.
class _AxisCell extends StatelessWidget {
  const _AxisCell({
    required this.axis,
    required this.color,
    required this.textSize,
    this.value,
  });

  final String axis;
  final Color color;
  final double textSize;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _kCellPad),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            axis,
            key: ValueKey('grid-axis-letter-$axis'),
            style: TextStyle(
              fontSize: textSize,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(width: _kCellGap),
          Text(
            _axisText(value),
            softWrap: false,
            style: TextStyle(
              fontSize: textSize,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
