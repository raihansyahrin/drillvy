import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';

/// Tinted pill for the work status (Complete / Not Complete).
class WorkStatusPillWidget extends StatelessWidget {
  const WorkStatusPillWidget({required this.status, super.key});

  final WorkStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final complete = status == WorkStatus.complete;
    final color = complete ? tokens.submittedAccent : tokens.draftAccent;
    final label = complete ? l10n.statusComplete : l10n.statusNotComplete;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 6),
            ),
            const SizedBox(width: 6),
            Flexible(
              // Never truncate: at large text the pill wraps instead.
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
