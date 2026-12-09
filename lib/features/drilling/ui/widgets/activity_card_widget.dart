import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import 'delete_draft_button_widget.dart';

class ActivityCardWidget extends StatelessWidget {
  const ActivityCardWidget({
    required this.activity,
    required this.onTap,
    this.onDelete,
    super.key,
  });

  final DrillingActivityModel activity;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  static final Map<String, DateFormat> _dateFormats = {};

  static String _formatDate(DateTime date, String localeName) {
    final formatter = _dateFormats.putIfAbsent(
      localeName,
      () => DateFormat.yMMMd(localeName),
    );
    return formatter.format(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final workStatus = activity.workStatus;
    final isDraft = activity.recordStatus == RecordStatus.draft;
    final statusColor = isDraft ? tokens.draftAccent : tokens.submittedAccent;
    final statusLabel = isDraft ? l10n.badgeDraft : l10n.badgeSubmitted;
    final hasDelete = isDraft && onDelete != null;

    final metadataWidgets = <Widget>[
      if (activity.activityDate != null)
        Text(
          _formatDate(activity.activityDate!, l10n.localeName),
          style: TextStyle(fontSize: 14, color: tokens.textSecondary),
        ),
      if (workStatus != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              workStatus == WorkStatus.complete
                  ? AppIcons.check
                  : AppIcons.moreHorizCircle,
              size: AppTokens.icon16,
              color: tokens.textSecondary,
            ),
            const SizedBox(width: AppTokens.space4),
            Flexible(
              child: Text(
                workStatus == WorkStatus.complete
                    ? l10n.statusComplete
                    : l10n.statusNotComplete,
                style: TextStyle(fontSize: 14, color: tokens.textSecondary),
              ),
            ),
          ],
        ),
    ];

    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppTokens.space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      activity.holeId,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              if (metadataWidgets.isNotEmpty || hasDelete) ...[
                const SizedBox(height: AppTokens.space8),
                Padding(
                  padding: EdgeInsets.only(
                    right: hasDelete ? 24 + AppTokens.space12 : 0,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: hasDelete ? 24 : 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: metadataWidgets.isEmpty
                          ? const SizedBox.shrink()
                          : Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppTokens.space12,
                              runSpacing: AppTokens.space4,
                              children: metadataWidgets,
                            ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hasDelete)
          Positioned(
            right: AppTokens.space4,
            bottom: AppTokens.space4,
            child: IconTheme.merge(
              data: IconThemeData(color: tokens.textSecondary),
              child: DeleteDraftButtonWidget(onPressed: onDelete!),
            ),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space20,
        vertical: AppTokens.space4,
      ),
      child: AppCard(
        onTap: onTap,
        padding: EdgeInsets.zero,
        child: content,
      ),
    );
  }
}
