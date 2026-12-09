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

  static const double _minHoleIdWidth = 72;

  /// Natural width of the status pill at the current text scale.
  static double _pillWidth(BuildContext context, WorkStatus status) {
    final l10n = AppLocalizations.of(context);
    final label = status == WorkStatus.complete
        ? l10n.statusComplete
        : l10n.statusNotComplete;
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    // Padding 12 + 12, dot 6, gap 6.
    return painter.width + 36;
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
          child: Row(
            children: [
              _Thumbnail(photoPath: activity.photoPath, tokens: tokens),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Line 1: Hole ID yields (ellipsis); the pill never does.
                    // When the pill leaves too little room, it drops below.
                    LayoutBuilder(
                      builder: (context, box) {
                        final holeId = Text(
                          activity.holeId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: tokens.textPrimary,
                            height: 1.2,
                          ),
                        );
                        if (workStatus == null) return holeId;
                        final pill = WorkStatusPillWidget(status: workStatus);
                        final pillWidth = _pillWidth(context, workStatus);
                        final sideBySide =
                            box.maxWidth - pillWidth - AppTokens.space8 >=
                            _minHoleIdWidth;
                        if (!sideBySide) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              holeId,
                              const SizedBox(height: AppTokens.space4),
                              pill,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: holeId),
                            const SizedBox(width: AppTokens.space8),
                            pill,
                          ],
                        );
                      },
                    ),
                    // Line 2: the full date on its own line, never cut.
                    if (activity.activityDate != null) ...[
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        AppDateFormat.date(
                          activity.activityDate!,
                          l10n.localeName,
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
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
