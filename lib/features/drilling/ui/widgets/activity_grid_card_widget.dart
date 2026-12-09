import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/models/sensor_reading_model.dart';
import 'photo_picker_widget.dart';

/// Compact card for the two-column grid: photo with a status overlay, hole
/// ID and the last saved sensor readings. Height follows the content.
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

/// Full-width 1 dp hairline with 8 dp above and below.
class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
    child: Divider(height: 1, thickness: 1, color: context.tokens.hairline),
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
                      maxWidth: constraints.maxWidth * 0.8,
                    ),
                    child: _StatusPill(status: status, label: statusLabel),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status overlay on the photo: colour dot and short text on a dark glass.
/// The label is the accessible name.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.label});

  final WorkStatus status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = status == WorkStatus.complete
        ? tokens.submittedAccent
        : tokens.draftAccent;
    return Semantics(
      label: label,
      child: DecoratedBox(
        key: const ValueKey('grid-status-pill'),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const ValueKey('grid-status-dot'),
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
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
