import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum AppButtonVariant { primary, outline, text, destructive }

enum AppButtonSize { regular, compact }

/// Marks the subtree as dialog actions. Inside it, `text` and `destructive`
/// become filled buttons (field fill + accent text, solid red + contrast text).
class AppDialogActionScope extends InheritedWidget {
  const AppDialogActionScope({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppDialogActionScope>() !=
      null;

  @override
  bool updateShouldNotify(AppDialogActionScope oldWidget) => false;
}

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.regular,
    this.isLoading = false,
    this.visualDisabled = false,
    this.fullWidth = false,
    this.minHeight,
    this.visualHeight,
    this.fontSize,
    this.fontWeight,
    this.semanticsLabel,
    this.autofocus = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final bool isLoading;
  final bool visualDisabled;
  final bool fullWidth;
  final double? minHeight;
  final double? visualHeight;
  final double? fontSize;
  final FontWeight? fontWeight;
  final String? semanticsLabel;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tapHeight = minHeight ?? 56.0;
    final effectiveVisualHeight =
        visualHeight ?? (size == AppButtonSize.compact ? 44.0 : 56.0);
    final effectiveFontSize = fontSize ?? 15.0;
    final effectiveFontWeight = fontWeight ?? FontWeight.w600;
    final isDisabled = onPressed == null || visualDisabled;
    final inDialog = AppDialogActionScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color foreground;
    final Color? background;
    final Color? borderColor;
    // Filled dialog look for text and destructive variants.
    final Color dialogBackground;
    final Color dialogForeground;
    switch (variant) {
      case AppButtonVariant.primary:
        background = isDisabled ? tokens.fieldFill : tokens.primary;
        foreground = isDisabled ? tokens.textSecondary : tokens.onPrimary;
        borderColor = null;
        dialogBackground = background;
        dialogForeground = foreground;
      case AppButtonVariant.outline:
        background = null;
        foreground = isDisabled ? tokens.textSecondary : tokens.draftAccent;
        borderColor = isDisabled
            ? tokens.border.withValues(alpha: 0.45)
            : tokens.draftAccent;
        dialogBackground = background ?? tokens.fieldFill;
        dialogForeground = foreground;
      case AppButtonVariant.text:
        background = null;
        foreground = isDisabled ? tokens.textSecondary : tokens.draftAccent;
        borderColor = null;
        dialogBackground = tokens.fieldFill;
        // Neutral text on the gray fill: no orange or pink on gray.
        dialogForeground = isDisabled
            ? tokens.textSecondary
            : tokens.textPrimary;
      case AppButtonVariant.destructive:
        background = null;
        foreground = tokens.danger;
        borderColor = null;
        // Solid red keeps contrast 4.5:1 with white (light) or black (dark).
        dialogBackground = isDisabled
            ? tokens.fieldFill
            : (isDark ? const Color(0xFFF04438) : const Color(0xFFD92D20));
        dialogForeground = isDisabled
            ? tokens.textSecondary
            : (isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF));
    }

    // Destructive is always a solid red fill; text is filled only in dialogs.
    final filled =
        variant != AppButtonVariant.primary &&
        variant != AppButtonVariant.outline &&
        (inDialog || variant == AppButtonVariant.destructive);
    final textColor = filled ? dialogForeground : foreground;

    final textWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: effectiveFontSize,
        fontWeight: effectiveFontWeight,
        color: textColor,
      ),
    );

    final innerStack = Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: isLoading ? 0.0 : 1.0, child: textWidget),
        if (isLoading)
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: textColor),
          ),
      ],
    );
    final innerContent = fullWidth
        ? innerStack
        : FittedBox(fit: BoxFit.scaleDown, child: innerStack);

    final effectiveOnPressed = isLoading ? null : onPressed;
    final minSize = Size(fullWidth ? double.infinity : 64, tapHeight);

    final Widget button;
    if (variant == AppButtonVariant.primary) {
      button = FilledButton(
        autofocus: autofocus,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(minSize),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppTokens.space20),
          ),
          backgroundColor: WidgetStatePropertyAll(background),
          foregroundColor: WidgetStatePropertyAll(foreground),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
        ),
        onPressed: effectiveOnPressed,
        child: innerContent,
      );
    } else if (filled) {
      button = FilledButton(
        autofocus: autofocus,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(minSize),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppTokens.space20),
          ),
          backgroundColor: WidgetStatePropertyAll(dialogBackground),
          foregroundColor: WidgetStatePropertyAll(dialogForeground),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
        ),
        onPressed: effectiveOnPressed,
        child: innerContent,
      );
    } else if (variant == AppButtonVariant.outline) {
      final verticalPad = ((tapHeight - effectiveVisualHeight) / 2).clamp(
        0.0,
        12.0,
      );
      button = OutlinedButton(
        autofocus: autofocus,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(minSize),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: verticalPad),
          ),
          side: const WidgetStatePropertyAll(BorderSide.none),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
          foregroundColor: WidgetStatePropertyAll(foreground),
        ),
        onPressed: effectiveOnPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(effectiveVisualHeight / 2),
            border: Border.all(color: borderColor!, width: 1.5),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: effectiveVisualHeight,
              minWidth: fullWidth ? double.infinity : 0,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
              ),
              child: Center(
                widthFactor: fullWidth ? null : 1,
                child: innerContent,
              ),
            ),
          ),
        ),
      );
    } else {
      button = TextButton(
        autofocus: autofocus,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(minSize),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppTokens.space16),
          ),
          foregroundColor: WidgetStatePropertyAll(foreground),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
        ),
        onPressed: effectiveOnPressed,
        child: innerContent,
      );
    }

    if (semanticsLabel == null) return button;
    return Semantics(
      label: semanticsLabel,
      button: true,
      enabled: effectiveOnPressed != null,
      excludeSemantics: true,
      child: button,
    );
  }
}
