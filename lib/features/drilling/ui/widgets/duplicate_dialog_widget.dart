import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
        : DateFormat.yMMMd(l10n.localeName).format(duplicate.activityDate!);

    return AlertDialog(
      title: Text(l10n.duplicateTitle),
      content: Text(l10n.duplicateBody(duplicate.holeId, dateText)),
      actions: [
        TextButton(
          onPressed: onOpenExisting,
          child: Text(l10n.openExisting),
        ),
        FilledButton(
          onPressed: onSaveAnyway,
          child: Text(l10n.saveAnyway),
        ),
      ],
    );
  }
}
