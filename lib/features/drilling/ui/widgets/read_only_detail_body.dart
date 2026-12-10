import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/detail_date_format.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/activity_draft_model.dart';
import 'constrained_body_widget.dart';
import 'photo_picker_widget.dart';
import 'sensor_capture_widget.dart';
import 'work_status_pill_widget.dart';

/// Metadata of a submitted record, opened from the detail AppBar info button.
Future<void> showSubmittedInfoSheet(
  BuildContext context,
  DateTime submittedAt,
) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final time = DateFormat.Hm(l10n.localeName).format(submittedAt);
  final when = '${AppDateFormat.date(submittedAt, l10n.localeName)}, $time';
  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.badgeSubmitted,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.submittedAtLine(when),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            l10n.readOnlySubmitted,
            style: TextStyle(fontSize: 15, color: tokens.textSecondary),
          ),
          const SizedBox(height: AppTokens.space20),
          AppButton(
            label: l10n.understood,
            fullWidth: true,
            onPressed: () => Navigator.of(sheetContext).pop(),
          ),
        ],
      ),
    ),
  );
}

class ReadOnlyDetailBody extends StatelessWidget {
  const ReadOnlyDetailBody({
    required this.draft,
    this.submittedAt,
    this.wide = false,
    super.key,
  });

  final ActivityDraftModel draft;

  /// Set once the record was submitted; shows the lock next to the status.
  final DateTime? submittedAt;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final workStatus = draft.workStatus;
    final accel = draft.accelerometer;
    final gyro = draft.gyroscope;

    final Widget detailCard = AppCard(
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
            DetailDateText(
              date: draft.activityDate!,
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
              children: [
                WorkStatusPillWidget(status: workStatus),
                // Decorative lock: marks the record as locked. Not a button.
                if (submittedAt != null)
                  Semantics(
                    label: l10n.badgeSubmitted,
                    child: AppIcon(
                      AppIcons.lock,
                      size: AppTokens.icon16,
                      color: tokens.textSecondary,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
    final Widget accelCard = SensorCaptureWidget(
      title: l10n.accelerometer,
      unit: 'm/s²',
      scale: 10.0,
      reading: accel,
      isCapturing: false,
      isUnsteady: false,
      readOnly: true,
      onCapture: () {},
    );
    final Widget gyroCard = SensorCaptureWidget(
      title: l10n.gyroscope,
      unit: 'rad/s',
      scale: 5.0,
      reading: gyro,
      isCapturing: false,
      isUnsteady: false,
      readOnly: true,
      onCapture: () {},
    );
    final Widget photoCard = PhotoPickerWidget(
      photoPath: draft.photoPath,
      pickingPhoto: false,
      readOnly: true,
      onPickSource: (_) {},
    );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          detailCard,
          const SizedBox(height: AppTokens.space12),
          accelCard,
          const SizedBox(height: AppTokens.space12),
          gyroCard,
          const SizedBox(height: AppTokens.space12),
          photoCard,
        ],
      );
    }
    return FormColumns(
      left: [
        detailCard,
        const SizedBox(height: AppTokens.space12),
        photoCard,
      ],
      right: [
        accelCard,
        const SizedBox(height: AppTokens.space12),
        gyroCard,
      ],
    );
  }
}
