import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DuplicateNoticeWidget extends StatelessWidget {
  const DuplicateNoticeWidget({
    super.key,
    required this.duplicate,
    required this.onOpenExisting,
  });

  final DrillingActivityModel duplicate;
  final VoidCallback onOpenExisting;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final dateText = duplicate.activityDate == null
        ? ''
        : DateFormat.yMMMd(l10n.localeName).format(duplicate.activityDate!);

    return Semantics(
      liveRegion: true,
      child: AppCard(
        padding: const EdgeInsets.all(AppTokens.space12),
        borderRadius: 16,
        borderColor: tokens.warning,
        showShadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(
                  AppIcons.infoCircle,
                  size: AppTokens.icon20,
                  color: tokens.warning,
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    l10n.duplicateBody(duplicate.holeId, dateText),
                    style: TextStyle(fontSize: 14, color: tokens.textPrimary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            AppButton(
              label: l10n.openExisting,
              variant: AppButtonVariant.text,
              onPressed: onOpenExisting,
            ),
          ],
        ),
      ),
    );
  }
}
