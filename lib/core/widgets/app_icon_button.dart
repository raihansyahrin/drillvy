import 'package:flutter/material.dart';

import 'app_icon.dart';

/// Icon-only button with a 56 dp hit area, a tooltip and a semantics label.
/// The visible glyph is [icon]; the hit area is [hitSize] square.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.hitSize = 56,
    super.key,
  });

  final AppIcon icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double hitSize;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: InkResponse(
          onTap: onPressed,
          containedInkWell: true,
          highlightShape: BoxShape.circle,
          child: SizedBox.square(
            dimension: hitSize,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}
