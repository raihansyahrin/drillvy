import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/models/sensor_reading_model.dart';
import 'photo_picker_widget.dart';

/// Compact card for the two-column grid: photo, hole ID, status and the
/// last saved sensor readings. Height follows the content.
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
            ),
            const SizedBox(height: AppTokens.space8),
            _HoleAndStatus(holeId: activity.holeId, workStatus: workStatus),
            const SizedBox(height: AppTokens.space8),
            _MiniSensor(
              label: l10n.accelerometer,
              reading: activity.accelerometer,
            ),
            const SizedBox(height: AppTokens.space8),
            _MiniSensor(label: l10n.gyroscope, reading: activity.gyroscope),
          ],
        ),
      ),
    );
  }
}

/// Text size of every value and label in the card. Equal on purpose.
const double _kTextSize = 12;

/// Width (at 1.0 text scale) where the status shows its text, not only a dot.
const double _kStatusTextMinWidth = 180;

class _HoleAndStatus extends StatelessWidget {
  const _HoleAndStatus({required this.holeId, required this.workStatus});

  final String holeId;
  final WorkStatus? workStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final status = workStatus;
    final scale =
        MediaQuery.textScalerOf(context).scale(_kTextSize) / _kTextSize;
    return LayoutBuilder(
      builder: (context, constraints) {
        final showStatusText =
            constraints.maxWidth >= _kStatusTextMinWidth * scale;
        return Row(
          children: [
            Expanded(
              child: Text(
                holeId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            if (status != null) ...[
              const SizedBox(width: AppTokens.space8),
              _StatusIndicator(
                status: status,
                label: status == WorkStatus.complete
                    ? l10n.statusComplete
                    : l10n.statusNotComplete,
                showText: showStatusText,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Small dot in the status colour, with the text only when there is room.
/// The label stays as the accessible name in both modes.
class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({
    required this.status,
    required this.label,
    required this.showText,
  });

  final WorkStatus status;
  final String label;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = status == WorkStatus.complete
        ? tokens.submittedAccent
        : tokens.draftAccent;
    final dot = Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return Semantics(
      label: label,
      child: showText
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                dot,
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _kTextSize,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            )
          : dot,
    );
  }
}

class _GridPhoto extends StatelessWidget {
  const _GridPhoto({
    required this.photoPath,
    required this.emptyText,
    required this.tokens,
  });

  final String? photoPath;
  final String emptyText;
  final AppTokens tokens;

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
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        child: path == null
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
      ),
    );
  }
}

/// Static readout of one sensor's last saved x, y, z. No live stream.
/// X, Y, Z sit side by side; Wrap is the last resort on very narrow cards.
class _MiniSensor extends StatelessWidget {
  const _MiniSensor({required this.label, required this.reading});

  final String label;
  final SensorReadingModel? reading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final r = reading;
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
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          children: [
            _AxisCell(axis: 'X', color: tokens.axisX, value: r?.x),
            _AxisCell(axis: 'Y', color: tokens.axisY, value: r?.y),
            _AxisCell(axis: 'Z', color: tokens.axisZ, value: r?.z),
          ],
        ),
      ],
    );
  }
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
        // ponytail: ellipsis at extreme text scale instead of FittedBox.
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
