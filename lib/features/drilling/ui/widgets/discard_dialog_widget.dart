import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

enum DiscardAction { saveDraft, discard, keepEditing }

class DiscardDialogWidget extends StatelessWidget {
  const DiscardDialogWidget({
    this.hasHoleId = false,
    super.key,
  });

  final bool hasHoleId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AppDialog(
      title: l10n.discardTitle,
      message: hasHoleId
          ? l10n.unsavedChangesBody
          : l10n.unsavedNeedHoleIdBody,
      actions: [
        if (hasHoleId)
          AppButton(
            label: l10n.saveAsDraftAction,
            variant: AppButtonVariant.primary,
            fullWidth: true,
            onPressed: () =>
                Navigator.of(context).pop(DiscardAction.saveDraft),
          ),
        AppButton(
          label: l10n.discard,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(DiscardAction.discard),
        ),
        AppButton(
          label: l10n.keepEditing,
          variant: AppButtonVariant.text,
          fullWidth: true,
          onPressed: () =>
              Navigator.of(context).pop(DiscardAction.keepEditing),
        ),
      ],
    );
  }
}
