import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class FormActionsWidget extends StatelessWidget {
  const FormActionsWidget({
    super.key,
    required this.isSaving,
    required this.remainingCount,
    required this.onSubmit,
    required this.onSaveDraft,
    this.sideBySide = false,
  });

  final bool isSaving;
  final int remainingCount;
  final VoidCallback onSubmit;
  final VoidCallback onSaveDraft;

  /// Wide layout: draft and submit share one row, each half width.
  final bool sideBySide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final incomplete = remainingCount > 0;

    final draftButton = AppButton(
      label: l10n.saveAsDraft,
      variant: AppButtonVariant.outline,
      fullWidth: true,
      minHeight: 56,
      fontSize: 15,
      fontWeight: FontWeight.bold,
      isLoading: isSaving,
      semanticsLabel: l10n.saveDraftSemantics,
      onPressed: onSaveDraft,
    );
    final submitButton = AppButton(
      label: l10n.submit,
      variant: AppButtonVariant.primary,
      fullWidth: true,
      minHeight: 64,
      fontSize: 15,
      isLoading: isSaving,
      visualDisabled: incomplete,
      semanticsLabel: l10n.submitSemantics,
      // Truly disabled until all required data is filled.
      onPressed: incomplete ? null : onSubmit,
    );

    if (sideBySide) {
      return Row(
        children: [
          Expanded(child: draftButton),
          const SizedBox(width: AppTokens.space8),
          Expanded(child: submitButton),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        draftButton,
        const SizedBox(height: AppTokens.space8),
        submitButton,
      ],
    );
  }
}
