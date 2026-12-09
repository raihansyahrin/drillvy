import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_perf.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/app_widgets.dart';
import '../l10n/generated/app_localizations.dart';

enum AppNavDestination { home, settings }

typedef _NavItemSpec = ({
  AppNavDestination destination,
  Key key,
  String route,
  AppIcons icon,
  String Function(AppLocalizations l10n) label,
});

class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.current});

  final AppNavDestination current;

  static const double height = 72;
  static const double bottomMargin = 8;
  static const double horizontalMargin = 16;

  /// Above this width the bar becomes a centered pill (see [pillWidth]).
  static const double wideWidth = 600;
  static const double _pillMaxWidth = 480;

  static double bottomClearance(BuildContext context) =>
      height + bottomMargin + 16 + MediaQuery.paddingOf(context).bottom;

  static final List<_NavItemSpec> _items = [
    (
      destination: AppNavDestination.home,
      key: const Key('nav-home'),
      route: '/',
      icon: AppIcons.home,
      label: (l10n) => l10n.navHome,
    ),
    (
      destination: AppNavDestination.settings,
      key: const Key('nav-settings'),
      route: '/settings',
      icon: AppIcons.settings,
      label: (l10n) => l10n.settings,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens =
        Theme.of(context).extension<AppTokens>() ??
        (isDark ? AppTokens.dark : AppTokens.light);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final useOpaqueFallback =
        !AppPerf.glassBlur ||
        disableAnimations ||
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context);

    final fillColor = useOpaqueFallback
        ? tokens.surfaceRaised
        : tokens.surfaceRaised.withValues(alpha: isDark ? 0.82 : 0.86);
    final borderColor = isDark
        ? AppColors.darkGlassBorder
        : AppColors.lightGlassBorder;
    final pillColor = isDark
        ? AppColors.darkGlassPill
        : AppColors.lightGlassPill;
    final pillStrokeColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.06);

    final barContent = Container(
      height: height,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(AppTokens.radius28),
        border: Border.all(color: borderColor, width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          for (final item in _items)
            Expanded(
              child: _NavBarItem(
                key: item.key,
                label: item.label(l10n),
                icon: item.icon,
                iconColor: current == item.destination
                    ? tokens.draftAccent
                    : tokens.textSecondary,
                pillColor: pillColor,
                pillStrokeColor: pillStrokeColor,
                selected: current == item.destination,
                disableAnimations: disableAnimations,
                onTap: () {
                  if (current != item.destination) {
                    context.go(item.route);
                  }
                },
              ),
            ),
        ],
      ),
    );

    final bar = RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTokens.radius28),
          boxShadow: const [
            BoxShadow(
              offset: Offset(0, 8),
              blurRadius: 24,
              color: AppColors.glassShadow,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radius28),
          child: useOpaqueFallback
              ? barContent
              : BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: barContent,
                ),
        ),
      ),
    );

    // Uses the width of the bar's own slot, not the screen: in a two-pane
    // tablet layout the home page is a narrow pane.
    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > wideWidth;
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              horizontalMargin,
              0,
              horizontalMargin,
              bottomMargin,
            ),
            // Wide: a centered pill of at most 480 dp, 60% of the width. A Row
            // (not Center) keeps the bar at its own height; Center would fill
            // the height the Scaffold gives and push the FAB off screen.
            child: wide
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: math.min(_pillMaxWidth, box.maxWidth * 0.6),
                        child: bar,
                      ),
                    ],
                  )
                : bar,
          );
        },
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    super.key,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.pillColor,
    required this.pillStrokeColor,
    required this.selected,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final AppIcons icon;
  final Color iconColor;
  final Color pillColor;
  final Color pillStrokeColor;
  final bool selected;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radius28),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 48,
              minHeight: AppNavBar.height,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: selected ? pillColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppTokens.radius28),
                  border: selected
                      ? Border.all(color: pillStrokeColor, width: 1)
                      : null,
                ),
                child: Center(
                  child: AppIcon(
                    icon,
                    size: AppTokens.icon24,
                    color: iconColor,
                    selected: selected,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
