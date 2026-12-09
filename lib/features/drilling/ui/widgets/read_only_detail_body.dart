import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/activity_draft_model.dart';
import 'photo_picker_widget.dart';
import 'sensor_capture_widget.dart';
import 'work_status_pill_widget.dart';

class ReadOnlyDetailBody extends StatelessWidget {
  const ReadOnlyDetailBody({
    required this.draft,
    required this.isSubmitted,
    required this.timestamp,
    super.key,
  });

  final ActivityDraftModel draft;
  final bool isSubmitted;
  // Submit time for a submitted record, last save time for a draft.
  final DateTime? timestamp;

  static String _formatChipText(AppLocalizations l10n, DateTime? ts) {
    if (ts == null) return l10n.readOnlyChip;
    final t = DateFormat.Hm(l10n.localeName).format(ts);
    return l10n.readOnlyChipWithTime(
      '${AppDateFormat.date(ts, l10n.localeName)} $t',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final workStatus = draft.workStatus;
    final accel = draft.accelerometer;
    final gyro = draft.gyroscope;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSubmitted)
          Semantics(
            readOnly: true,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.fieldFill,
                  borderRadius: BorderRadius.circular(AppTokens.radius16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12,
                    vertical: AppTokens.space8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        AppIcons.lock,
                        size: AppTokens.icon16,
                        color: tokens.textSecondary,
                      ),
                      const SizedBox(width: AppTokens.space8),
                      Flexible(
                        child: Text(
                          _formatChipText(l10n, timestamp),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (isSubmitted) const SizedBox(height: AppTokens.space12),
        AppCard(
          borderRadius: AppTokens.radius28,
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSectionLabel(l10n.fieldDate),
              const SizedBox(height: AppTokens.space4),
              if (draft.activityDate == null)
                EmptyStateRow(icon: AppIcons.calendar, text: l10n.emptyDate)
              else
                Text(
                  AppDateFormat.date(draft.activityDate!, l10n.localeName),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: tokens.textPrimary,
                  ),
                ),
              Divider(color: tokens.hairline, height: AppTokens.space24),
              AppSectionLabel(l10n.fieldHoleId),
              const SizedBox(height: AppTokens.space4),
              if (draft.holeId.isEmpty)
                EmptyStateRow(icon: AppIcons.infoCircle, text: l10n.emptyHoleId)
              else
                Text(
                  draft.holeId,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              Divider(color: tokens.hairline, height: AppTokens.space24),
              AppSectionLabel(l10n.fieldStatus),
              const SizedBox(height: AppTokens.space8),
              if (workStatus == null)
                EmptyStateRow(icon: AppIcons.check, text: l10n.emptyStatus)
              else
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space4,
                  children: [WorkStatusPillWidget(status: workStatus)],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        SensorCaptureWidget(
          title: l10n.accelerometer,
          unit: 'm/s²',
          scale: 10.0,
          reading: accel,
          isCapturing: false,
          isUnsteady: false,
          readOnly: true,
          onCapture: () {},
        ),
        const SizedBox(height: AppTokens.space12),
        SensorCaptureWidget(
          title: l10n.gyroscope,
          unit: 'rad/s',
          scale: 5.0,
          reading: gyro,
          isCapturing: false,
          isUnsteady: false,
          readOnly: true,
          onCapture: () {},
        ),
        const SizedBox(height: AppTokens.space12),
        PhotoPickerWidget(
          photoPath: draft.photoPath,
          pickingPhoto: false,
          readOnly: true,
          onPickSource: (_) {},
        ),
      ],
    );
  }
}
