import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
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

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final workStatus = activity.workStatus;
    final isDraft = activity.recordStatus == RecordStatus.draft;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.holeId,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (activity.activityDate != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(activity.activityDate!),
                        style: TextStyle(color: tokens.textSecondary),
                      ),
                    ],
                    if (workStatus != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            workStatus == WorkStatus.complete
                                ? Icons.check_circle_outline
                                : Icons.pending_outlined,
                            size: 18,
                            color: workStatus == WorkStatus.complete
                                ? tokens.submittedAccent
                                : tokens.draftAccent,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              workStatus == WorkStatus.complete
                                  ? l10n.statusComplete
                                  : l10n.statusNotComplete,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (isDraft && onDelete != null)
                DeleteDraftButtonWidget(onPressed: onDelete!),
            ],
          ),
        ),
      ),
    );
  }
}
