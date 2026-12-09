import 'dart:io';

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
            _MiniSensor(
              label: l10n.accelerometer,
              reading: activity.accelerometer,
            ),
            const _SectionDivider(),
            _MiniSensor(label: l10n.gyroscope, reading: activity.gyroscope),
          ],
        ),
      ),
    );
  }
}

/// Text size of every value and label in the card. Equal on purpose.
const double _kTextSize = 12;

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

/// 1 dp vertical hairline between two axis cells, 8 dp clear on each side.
class _VerticalHairline extends StatelessWidget {
  const _VerticalHairline();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppTokens.space8),
    child: Container(
      key: const ValueKey('grid-vertical-divider'),
      width: 1,
      color: context.tokens.hairline,
    ),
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

/// Static readout of one sensor's last saved x, y, z. No live stream.
/// X, Y, Z sit side by side with hairlines between them. At large text
/// scale they wrap instead and the hairlines are hidden.
class _MiniSensor extends StatelessWidget {
  const _MiniSensor({required this.label, required this.reading});

  final String label;
  final SensorReadingModel? reading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final r = reading;
    final cells = [
      _AxisCell(axis: 'X', color: tokens.axisX, value: r?.x),
      _AxisCell(axis: 'Y', color: tokens.axisY, value: r?.y),
      _AxisCell(axis: 'Z', color: tokens.axisZ, value: r?.z),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        // Row needs three natural cell widths plus two hairlines with 8 dp
        // each side. If that does not fit, wrap instead of overflowing.
        final needed =
            _axisCellWidth('X', r?.x, scaler) +
            _axisCellWidth('Y', r?.y, scaler) +
            _axisCellWidth('Z', r?.z, scaler) +
            2 * (1 + 2 * AppTokens.space8);
        final wrap = scaler.scale(1) > _kWrapTextScale || needed > box.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: _kTextSize,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            if (wrap)
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space4,
                children: cells,
              )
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
      },
    );
  }
}

const _letterStyle = TextStyle(
  fontSize: _kTextSize,
  fontWeight: FontWeight.bold,
);
const _valueStyle = TextStyle(
  fontSize: _kTextSize,
  fontWeight: FontWeight.w500,
  fontFeatures: [FontFeature.tabularFigures()],
);

/// Natural width of one axis cell at the current text scale. Same text and
/// spacing as _AxisCell, so the fit check and the layout agree.
double _axisCellWidth(String axis, double? value, TextScaler scaler) {
  double measure(String text, TextStyle style) {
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

  final text = value == null ? '–' : value.toStringAsFixed(1);
  return measure(axis, _letterStyle) + 6 + measure(text, _valueStyle);
}

/// Coloured axis letter followed by its value. En dash when not captured.
class _AxisCell extends StatelessWidget {
  const _AxisCell({required this.axis, required this.color, this.value});

  final String axis;
  final Color color;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = value == null ? '–' : value!.toStringAsFixed(1);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          axis,
          key: ValueKey('grid-axis-letter-$axis'),
          style: TextStyle(
            fontSize: _kTextSize,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 6),
        // Flexible keeps the cell inside its box. Values are never shrunk
        // or cut with an ellipsis; a value wider than its cell paints over.
        Flexible(
          child: Text(
            text,
            softWrap: false,
            style: TextStyle(
              fontSize: _kTextSize,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: tokens.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
