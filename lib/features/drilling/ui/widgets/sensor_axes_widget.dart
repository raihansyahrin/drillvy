import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class SensorAxesWidget extends StatelessWidget {
  const SensorAxesWidget({super.key, required this.unit});

  final String unit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;

    return Semantics(
      label: l10n.xyz('X', 'Y', 'Z', unit),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.screen_rotation_alt,
            size: 20,
            color: tokens.textSecondary,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'X · Y · Z',
              style: TextStyle(fontSize: 14, color: tokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
