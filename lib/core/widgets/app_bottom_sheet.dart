import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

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
      AppTokens.space12,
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
            child: _content(tokens),
          ),
        ],
      ),
    );
  }

  Widget _content(AppTokens tokens) {
    final scroll = SingleChildScrollView(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          if (title != null) ...[
            const SizedBox(height: AppTokens.space16),
            Text(
              title!,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.space12),
          child,
        ],
      ),
    );
    return SafeArea(
      top: false,
      child: footer == null
          ? scroll
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: scroll),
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
