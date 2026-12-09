import 'package:flutter/material.dart';

import 'app_tokens.dart';

class HeaderFadeBackground extends StatelessWidget {
  const HeaderFadeBackground({required this.child, super.key});

  final Widget child;

  static const double fadeHeight = 320;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fadeTransparent = tokens.headerFadeStart.withValues(alpha: 0);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: fadeHeight,
          child: IgnorePointer(
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          tokens.headerFadeStart.withValues(
                            alpha: tokens.headerFadeStart.a * 0.34,
                          ),
                          fadeTransparent,
                        ],
                        stops: const [0.0, 0.72],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.topLeft,
                        radius: 0.95,
                        colors: [
                          tokens.headerFadeStart,
                          tokens.headerFadeStart.withValues(
                            alpha: tokens.headerFadeStart.a * 0.25,
                          ),
                          fadeTransparent,
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
