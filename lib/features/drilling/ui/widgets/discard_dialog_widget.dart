import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class DiscardDialogWidget extends StatelessWidget {
  const DiscardDialogWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.discardTitle),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.keepEditing),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.discard),
        ),
      ],
    );
  }
}
