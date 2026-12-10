import 'package:drillvy/core/utils/app_date_format.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class DuplicateDialogWidget extends StatelessWidget {
  const DuplicateDialogWidget({
    super.key,
    required this.duplicate,
    required this.onOpenExisting,
    required this.onSaveAnyway,
  });

  final DrillingActivityModel duplicate;
  final VoidCallback onOpenExisting;
  final VoidCallback onSaveAnyway;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dateText = duplicate.activityDate == null
        ? ''
        : AppDateFormat.date(duplicate.activityDate!, l10n.localeName);

    return AppDialog(
      title: l10n.duplicateTitle,
      message: l10n.duplicateBody(duplicate.holeId, dateText),
      actions: [
        AppButton(
          label: l10n.saveAnyway,
          variant: AppButtonVariant.primary,
          fullWidth: true,
          onPressed: onSaveAnyway,
        ),
        AppButton(
          label: l10n.openExisting,
          variant: AppButtonVariant.text,
          fullWidth: true,
          onPressed: onOpenExisting,
        ),
      ],
    );
  }
}
