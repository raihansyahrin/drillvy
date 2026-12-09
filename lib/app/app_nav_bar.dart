import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../l10n/generated/app_localizations.dart';

enum AppNavDestination { home, settings }

typedef _NavItemSpec = ({
  AppNavDestination destination,
  Key key,
  String route,
  IconData activeIcon,
  IconData inactiveIcon,
  String Function(AppLocalizations l10n) label,
});

class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.current});

  final AppNavDestination current;

  static const double height = 72;
  static const double bottomMargin = 8;
  static const double horizontalMargin = 16;

  static double bottomClearance(BuildContext context) =>
      height + bottomMargin + 16 + MediaQuery.paddingOf(context).bottom;

  static final List<_NavItemSpec> _items = [
    (
      destination: AppNavDestination.home,
      key: const Key('nav-home'),
      route: '/',
      activeIcon: Icons.home_rounded,
      inactiveIcon: Icons.home_outlined,
      label: (l10n) => l10n.navHome,
    ),
    (
      destination: AppNavDestination.settings,
      key: const Key('nav-settings'),
      route: '/settings',
      activeIcon: Icons.settings,
      inactiveIcon: Icons.settings_outlined,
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
    final reduceTransparency =
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final fillColor = reduceTransparency
        ? tokens.surfaceRaised
        : tokens.surfaceRaised.withValues(alpha: isDark ? 0.50 : 0.60);
    final borderColor = isDark
        ? AppColors.darkGlassBorder
        : AppColors.lightGlassBorder;
    final pillColor = isDark
        ? AppColors.darkGlassPill
        : AppColors.lightGlassPill;

    final barContent = Container(
      height: height,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(36),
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
                icon: current == item.destination
                    ? item.activeIcon
                    : item.inactiveIcon,
                iconColor: tokens.textPrimary,
                pillColor: pillColor,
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

    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          horizontalMargin,
          0,
          horizontalMargin,
          bottomMargin,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            boxShadow: const [
              BoxShadow(
                offset: Offset(0, 8),
                blurRadius: 24,
                color: AppColors.glassShadow,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: reduceTransparency
                ? barContent
                : BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: barContent,
                  ),
          ),
        ),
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
    required this.selected,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color pillColor;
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
          borderRadius: BorderRadius.circular(28),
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
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Center(
                  child: Icon(icon, size: 28, color: iconColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
