import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/utils/app_date_format.dart';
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
            builder: (context, box) {
              final maxPillWidth =
                  (box.maxWidth -
                          _thumbSize -
                          AppTokens.space12 -
                          AppTokens.space8 -
                          AppTokens.space4 -
                          AppTokens.icon20 -
                          36)
                      .clamp(0.0, double.infinity);
              return Row(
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
                        // Line 2: the full date, always one row. It shrinks
                        // to fit when a long status pill takes the width.
                        if (activity.activityDate != null) ...[
                          const SizedBox(height: AppTokens.space4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              AppDateFormat.date(
                                activity.activityDate!,
                                l10n.localeName,
                              ),
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 14,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (workStatus != null) ...[
                    const SizedBox(width: AppTokens.space8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxPillWidth),
                      child: WorkStatusPillWidget(status: workStatus),
                    ),
                  ],
                  const SizedBox(width: AppTokens.space4),
                  ExcludeSemantics(
                    child: AppIcon(
                      AppIcons.navArrowRight,
                      size: AppTokens.icon20,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              );
            },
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
      borderRadius: BorderRadius.circular(AppTokens.radius12),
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
