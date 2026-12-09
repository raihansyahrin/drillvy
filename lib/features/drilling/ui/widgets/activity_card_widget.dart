import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import 'work_status_pill_widget.dart';

class ActivityCardWidget extends StatelessWidget {
  const ActivityCardWidget({
    required this.activity,
    required this.onTap,
    super.key,
  });

  final DrillingActivityModel activity;
  final VoidCallback onTap;

  static const double _thumbSize = 56;
  // Decode at 2x the thumbnail size so the image stays sharp and cheap.
  static const int _thumbDecodePx = 112;

  static final Map<String, DateFormat> _dateFormats = {};

  static String _formatDate(DateTime date, String localeName) {
    final formatter = _dateFormats.putIfAbsent(
      localeName,
      () => DateFormat('EEE, d MMM y', localeName),
    );
    return formatter.format(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final workStatus = activity.workStatus;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space20,
          vertical: AppTokens.space4,
        ),
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.all(AppTokens.space12),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                _Thumbnail(photoPath: activity.photoPath, tokens: tokens),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.holeId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: tokens.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      if (activity.activityDate != null) ...[
                        const SizedBox(height: AppTokens.space4),
                        Text(
                          _formatDate(activity.activityDate!, l10n.localeName),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 14,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                // Pill keeps its natural width (never ellipsized); the Hole ID
                // column yields space first.
                if (workStatus != null)
                  ConstrainedBox(
                    // Cap the pill at half the row so Hole ID yields first.
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.5,
                    ),
                    child: WorkStatusPillWidget(status: workStatus),
                  ),
                const SizedBox(width: AppTokens.space4),
                ExcludeSemantics(
                  child: AppIcon(
                    AppIcons.navArrowRight,
                    size: AppTokens.icon20,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.photoPath, required this.tokens});

  final String? photoPath;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: tokens.fieldFill,
      child: Center(
        child: AppIcon(
          AppIcons.mediaImage,
          size: AppTokens.icon20,
          color: tokens.textSecondary,
        ),
      ),
    );
    final path = photoPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox.square(
        dimension: ActivityCardWidget._thumbSize,
        child: path == null
            ? placeholder
            : Image.file(
                File(path),
                width: ActivityCardWidget._thumbSize,
                height: ActivityCardWidget._thumbSize,
                cacheWidth: ActivityCardWidget._thumbDecodePx,
                cacheHeight: ActivityCardWidget._thumbDecodePx,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
