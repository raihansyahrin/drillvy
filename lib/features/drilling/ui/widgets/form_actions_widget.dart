import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class FormActionsWidget extends StatelessWidget {
  const FormActionsWidget({
    super.key,
    required this.isSaving,
    required this.onSaveDraft,
    required this.onSubmit,
  });

  final bool isSaving;
  final VoidCallback onSaveDraft;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const minActionSize = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(double.infinity, 64)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: l10n.saveAsDraft,
          button: true,
          child: OutlinedButton(
            style: minActionSize,
            onPressed: isSaving ? null : onSaveDraft,
            child: Text(l10n.saveAsDraft),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: l10n.submit,
          button: true,
          child: FilledButton(
            style: minActionSize,
            onPressed: isSaving ? null : onSubmit,
            child: isSaving
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.submit),
          ),
        ),
      ],
    );
  }
}
