import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';

class DeleteDraftButtonWidget extends StatelessWidget {
  const DeleteDraftButtonWidget({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      icon: Icon(Icons.delete_outline, semanticLabel: l10n.deleteDraft),
      tooltip: l10n.deleteDraft,
      constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
      onPressed: onPressed,
    );
  }
}
