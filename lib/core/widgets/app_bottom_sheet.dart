import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_tokens.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.radius28),
      ),
    ),
    builder: builder,
  );
}

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    required this.child,
    this.title,
    this.footer,
    this.padding = const EdgeInsets.fromLTRB(
      AppTokens.space20,
      AppTokens.space4,
      AppTokens.space20,
      AppTokens.space20,
    ),
    super.key,
  });

  final String? title;

  /// Pinned under the scrolling content (e.g. Reset / Apply).
  final Widget? footer;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.vertical(
      top: Radius.circular(AppTokens.radius28),
    );

    return Material(
      color: tokens.surfaceRaised,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.4],
                    colors: [
                      tokens.primary.withValues(alpha: 0.20),
                      tokens.primary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 1,
            child: ColoredBox(
              color: isDark ? const Color(0x24FFFFFF) : const Color(0x14000000),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: _content(context, tokens),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, AppTokens tokens) {
    final closeLabel =
        Localizations.of<AppLocalizations>(
          context,
          AppLocalizations,
        )?.closeAction ??
        'Close';
    final header = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppTokens.space12),
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.textSecondary.withValues(alpha: 0.5),
              // Radius 2-3 dp: tiny bar/indicator corner, no token.
              borderRadius: BorderRadius.circular(3),
            ),
            child: const SizedBox(width: 36, height: 5),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: AppTokens.space20,
            right: AppTokens.space4,
          ),
          child: Row(
            children: [
              Expanded(
                child: title == null
                    ? const SizedBox.shrink()
                    : Text(
                        title!,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: tokens.textPrimary,
                        ),
                      ),
              ),
              AppIconButton(
                icon: AppIcon(
                  AppIcons.xmark,
                  size: AppTokens.icon24,
                  color: tokens.textSecondary,
                ),
                tooltip: closeLabel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
    final scroll = SingleChildScrollView(padding: padding, child: child);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          Flexible(child: scroll),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space20,
                AppTokens.space8,
                AppTokens.space20,
                AppTokens.space20,
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}
