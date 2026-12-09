import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';

/// Pinned sliver header for a date group. Flutter 3.44 has no SliverPinnedHeader
/// widget, so this is SliverPersistentHeader(pinned: true) with a fixed extent.
class ActivityDateHeaderDelegate extends SliverPersistentHeaderDelegate {
  const ActivityDateHeaderDelegate(this.label);

  static const double extent = 36;

  final String label;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ActivityDateHeader(label: label);
  }

  @override
  bool shouldRebuild(ActivityDateHeaderDelegate oldDelegate) =>
      oldDelegate.label != label;
}

/// Sticky date label for a group of home list cards. Solid page colour at
/// 92% alpha, no blur, so cards slide under it cheaply.
class ActivityDateHeader extends StatelessWidget {
  const ActivityDateHeader({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      header: true,
      child: ColoredBox(
        color: tokens.surface.withValues(alpha: 0.92),
        child: SizedBox(
          height: 36,
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space20),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppSectionLabel(label),
            ),
          ),
        ),
      ),
    );
  }
}
