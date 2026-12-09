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
  });

  final bool isSaving;
  final int remainingCount;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (remainingCount > 0) ...[
          Text(
            l10n.fillRemainingToSubmit(remainingCount),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
        ],
        AppButton(
          label: l10n.submit,
          variant: AppButtonVariant.primary,
          fullWidth: true,
          minHeight: 64,
          fontSize: 15,
          isLoading: isSaving,
          visualDisabled: remainingCount > 0,
          semanticsLabel: l10n.submitSemantics,
          onPressed: onSubmit,
        ),
      ],
    );
  }
}
