import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.space20),
    this.borderRadius = AppTokens.space24,
    this.onTap,
    this.showShadow,
    this.color,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool? showShadow;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useShadow = showShadow ?? !isDark;

    final decoration = BoxDecoration(
      color: color ?? tokens.cardFill,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor ?? tokens.cardBorder, width: 1),
      boxShadow: useShadow
          ? const [
              BoxShadow(
                color: AppColors.lightCardShadow,
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ]
          : null,
    );

    final padded = Padding(padding: padding, child: child);

    if (onTap == null) {
      return RepaintBoundary(
        child: DecoratedBox(decoration: decoration, child: padded),
      );
    }

    return RepaintBoundary(
      child: _AppPressScale(
        onTap: onTap!,
        decoration: decoration,
        borderRadius: borderRadius,
        child: padded,
      ),
    );
  }
}

class _AppPressScale extends StatefulWidget {
  const _AppPressScale({
    required this.onTap,
    required this.decoration,
    required this.borderRadius,
    required this.child,
  });

  final VoidCallback onTap;
  final BoxDecoration decoration;
  final double borderRadius;
  final Widget child;

  @override
  State<_AppPressScale> createState() => _AppPressScaleState();
}

class _AppPressScaleState extends State<_AppPressScale> {
  final ValueNotifier<bool> _pressed = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final staticSurface = DecoratedBox(
      decoration: widget.decoration,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => _pressed.value = true,
          onTapUp: (_) => _pressed.value = false,
          onTapCancel: () => _pressed.value = false,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: widget.child,
        ),
      ),
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _pressed,
      child: staticSurface,
      builder: (context, pressed, child) => AnimatedScale(
        scale: pressed ? 0.98 : 1.0,
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
  }
}
