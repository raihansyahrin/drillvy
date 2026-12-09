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
    required this.onGoToMissing,
    required this.onSaveDraft,
  });

  final bool isSaving;
  final int remainingCount;
  final VoidCallback onSubmit;
  // Scrolls to and focuses the first missing field.
  final VoidCallback onGoToMissing;
  final VoidCallback onSaveDraft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final incomplete = remainingCount > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (incomplete) ...[
          Semantics(
            button: true,
            label: l10n.goToMissingField,
            excludeSemantics: true,
            child: InkWell(
              onTap: onGoToMissing,
              child: SizedBox(
                height: 56,
                child: Center(
                  child: Text(
                    l10n.fillRemainingToSubmit(remainingCount),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        AppButton(
          label: l10n.saveAsDraft,
          variant: AppButtonVariant.outline,
          fullWidth: true,
          minHeight: 56,
          fontSize: 15,
          fontWeight: FontWeight.bold,
          isLoading: isSaving,
          semanticsLabel: l10n.saveDraftSemantics,
          onPressed: onSaveDraft,
        ),
        const SizedBox(height: AppTokens.space8),
        AppButton(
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
        ),
      ],
    );
  }
}
