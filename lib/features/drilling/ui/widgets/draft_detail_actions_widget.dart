import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Edit and delete buttons shown under the read-only detail of a draft.
class DraftDetailActionsWidget extends StatelessWidget {
  const DraftDetailActionsWidget({
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: l10n.editAction,
          variant: AppButtonVariant.primary,
          fullWidth: true,
          minHeight: 56,
          onPressed: onEdit,
        ),
        const SizedBox(height: AppTokens.space12),
        AppButton(
          label: l10n.deleteAction,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          minHeight: 56,
          onPressed: onDelete,
        ),
      ],
    );
  }
}

/// Confirm dialog for deleting a draft. Resolves to true when the user confirms.
class DeleteDraftDialogWidget extends StatelessWidget {
  const DeleteDraftDialogWidget({required this.holeId, super.key});

  final String holeId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: l10n.deleteDraftConfirmTitle(holeId),
      message: l10n.deleteDraftConfirmBody,
      actions: [
        AppButton(
          label: l10n.deleteAction,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        AppButton(
          label: l10n.cancelAction,
          variant: AppButtonVariant.text,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
