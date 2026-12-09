import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/models/sensor_reading_model.dart';
import 'photo_picker_widget.dart';
import 'work_status_pill_widget.dart';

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
            Text(
              activity.holeId,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
            if (workStatus != null) ...[
              const SizedBox(height: AppTokens.space8),
              WorkStatusPillWidget(status: workStatus),
            ],
            const SizedBox(height: AppTokens.space8),
            _MiniSensor(
              label: l10n.accelerometer,
              reading: activity.accelerometer,
            ),
            const SizedBox(height: AppTokens.space4),
            _MiniSensor(label: l10n.gyroscope, reading: activity.gyroscope),
          ],
        ),
      ),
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
class _MiniSensor extends StatelessWidget {
  const _MiniSensor({required this.label, required this.reading});

  final String label;
  final SensorReadingModel? reading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final r = reading;
    final values = r == null
        ? '–'
        : '${r.x.toStringAsFixed(1)}  ${r.y.toStringAsFixed(1)}  '
              '${r.z.toStringAsFixed(1)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: tokens.textSecondary),
        ),
        Text(
          values,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: tokens.textPrimary,
          ),
        ),
      ],
    );
  }
}
