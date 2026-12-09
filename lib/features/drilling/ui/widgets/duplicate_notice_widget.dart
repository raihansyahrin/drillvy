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

  static final Map<String, DateFormat> _dateFormats = {};

  static String _formatDate(DateTime date, String localeName) {
    final formatter = _dateFormats.putIfAbsent(
      localeName,
      () => DateFormat.MMMd(localeName),
    );
    return formatter.format(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final dateText = duplicate.activityDate == null
        ? ''
        : _formatDate(duplicate.activityDate!, l10n.localeName);

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.warning.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppTokens.space12,
            right: AppTokens.space4,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppIcon(
                AppIcons.warningTriangle,
                size: AppTokens.icon16,
                color: tokens.warning,
              ),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  l10n.duplicateInlineWarning(duplicate.holeId, dateText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space4),
              AppButton(
                label: l10n.viewAction,
                variant: AppButtonVariant.text,
                size: AppButtonSize.compact,
                fontSize: 13,
                onPressed: onOpenExisting,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
