import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import 'delete_draft_button_widget.dart';
import 'work_status_pill_widget.dart';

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
    final hasDelete = isDraft && onDelete != null;

    final metadataWidgets = <Widget>[
      if (activity.activityDate != null)
        Text(
          _formatDate(activity.activityDate!, l10n.localeName),
          style: TextStyle(fontSize: 14, color: tokens.textSecondary),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space20,
        vertical: AppTokens.space4,
      ),
      child: AppCard(
        onTap: onTap,
        padding: EdgeInsets.fromLTRB(
          AppTokens.space20,
          AppTokens.space16,
          AppTokens.space20,
          AppTokens.space16,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.holeId,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    if (metadataWidgets.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.space8),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppTokens.space8,
                        runSpacing: AppTokens.space4,
                        children: metadataWidgets,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              // Fixed right rail: pill (intrinsic width, may wrap, never truncates)
              // then a fixed 56 dp delete slot. Same x for every card.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.55,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (workStatus != null)
                      Flexible(child: WorkStatusPillWidget(status: workStatus)),
                    if (workStatus != null)
                      const SizedBox(width: AppTokens.space12),
                    SizedBox.square(
                      dimension: 56,
                      child: hasDelete
                          ? IconTheme.merge(
                              data: IconThemeData(color: tokens.textSecondary),
                              child: DeleteDraftButtonWidget(
                                onPressed: onDelete!,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
