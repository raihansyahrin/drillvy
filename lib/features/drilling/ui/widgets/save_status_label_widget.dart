import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SaveStatusLabelWidget extends StatelessWidget {
  const SaveStatusLabelWidget({super.key, required this.lastSavedAt});

  final DateTime? lastSavedAt;

  @override
  Widget build(BuildContext context) {
    if (lastSavedAt == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final formattedTime = DateFormat.Hm(l10n.localeName).format(lastSavedAt!);

    return Text(
      l10n.savedOnDevice(formattedTime),
      maxLines: 1,
      textAlign: TextAlign.end,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13, color: tokens.textSecondary),
    );
  }
}
