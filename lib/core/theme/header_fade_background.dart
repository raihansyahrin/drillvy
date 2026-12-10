import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// The two gradients behind every screen header. Shared with the sticky date
/// header so it can paint the same pixels at its own screen position.
class HeaderFadeLayer extends StatelessWidget {
  const HeaderFadeLayer({super.key});

  static LinearGradient linearFor(AppTokens tokens) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      tokens.headerFadeStart.withValues(alpha: tokens.headerFadeStart.a * 0.34),
      tokens.headerFadeStart.withValues(alpha: 0),
    ],
    stops: const [0.0, 0.72],
  );

  static RadialGradient radialFor(AppTokens tokens) => RadialGradient(
    center: Alignment.topLeft,
    radius: 0.95,
    colors: [
      tokens.headerFadeStart,
      tokens.headerFadeStart.withValues(alpha: tokens.headerFadeStart.a * 0.25),
      tokens.headerFadeStart.withValues(alpha: 0),
    ],
    stops: const [0.0, 0.5, 1.0],
  );

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(decoration: BoxDecoration(gradient: linearFor(tokens))),
        DecoratedBox(decoration: BoxDecoration(gradient: radialFor(tokens))),
      ],
    );
  }
}

class HeaderFadeBackground extends StatelessWidget {
  const HeaderFadeBackground({required this.child, super.key});

  final Widget child;

  static const double fadeHeight = 320;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: fadeHeight,
          child: const IgnorePointer(
            child: RepaintBoundary(child: HeaderFadeLayer()),
          ),
        ),
        child,
      ],
    );
  }
}
