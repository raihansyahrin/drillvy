import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_icon.dart';

/// Tappable form field shell: fill, accent border, tinted trailing icon, press scale.
class AppFieldTile extends StatefulWidget {
  const AppFieldTile({
    required this.child,
    required this.trailingIcon,
    this.onTap,
    this.borderColor,
    this.borderWidth = 1,
    super.key,
  });

  final Widget child;
  final AppIcons trailingIcon;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double borderWidth;

  @override
  State<AppFieldTile> createState() => _AppFieldTileState();
}

class _AppFieldTileState extends State<AppFieldTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(AppTokens.radius16);
    final enabled = widget.onTap != null;
    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: const Duration(milliseconds: 120),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color:
                widget.borderColor ?? tokens.draftAccent.withValues(alpha: 0.4),
            width: widget.borderWidth,
          ),
        ),
        child: Material(
          color: tokens.fieldFillRaised,
          borderRadius: radius,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: enabled
                ? (value) => setState(() => _pressed = value)
                : null,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 58),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space20,
                  vertical: AppTokens.space12,
                ),
                child: Row(
                  children: [
                    Expanded(child: widget.child),
                    const SizedBox(width: AppTokens.space8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.draftAccent.withValues(alpha: 0.14),
                      ),
                      child: SizedBox.square(
                        dimension: 32,
                        child: Center(
                          child: AppIcon(
                            widget.trailingIcon,
                            size: AppTokens.icon20,
                            color: tokens.draftAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
