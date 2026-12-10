import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/features/drilling/ui/pages/form_scroll_controller.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Bottom gradient that hints at more content below the form.
class FormBottomFade extends StatelessWidget {
  const FormBottomFade({required this.scroll, super.key});

  final FormScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 160,
      child: IgnorePointer(
        child: ValueListenableBuilder<bool>(
          valueListenable: scroll.showBottomFade,
          builder: (context, visible, _) {
            if (!visible) return const SizedBox.shrink();
            return ScrollChrome(
              shown: scroll.headerShown,
              child: RepaintBoundary(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        tokens.surface.withValues(alpha: 0),
                        Color.alphaBlend(
                          tokens.primary.withValues(alpha: 0.18),
                          tokens.surface,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Round button at the bottom that scrolls the form to its end.
class FormScrollDownArrow extends StatelessWidget {
  const FormScrollDownArrow({required this.scroll, super.key});

  final FormScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 24,
      child: ScrollDownHitGate(
        canHit: scroll.canHitScrollDown,
        child: ValueListenableBuilder<bool>(
          valueListenable: scroll.showScrollDown,
          builder: (context, visible, _) {
            if (!visible) return const SizedBox.shrink();
            return ScrollChrome(
              shown: scroll.headerShown,
              child: Center(
                child: Semantics(
                  button: true,
                  label: l10n.scrollToBottom,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: scroll.scrollToBottom,
                    child: SizedBox.square(
                      dimension: 56,
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.fieldFill,
                            shape: BoxShape.circle,
                            border: Border.all(color: tokens.hairline),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: SizedBox.square(
                            dimension: 56,
                            child: Center(
                              child: AppIcon(
                                AppIcons.arrowDown,
                                size: AppTokens.icon20,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Blocks hit tests while [canHit] is false, so a hidden arrow takes no taps.
class ScrollDownHitGate extends SingleChildRenderObjectWidget {
  const ScrollDownHitGate({
    required this.canHit,
    required super.child,
    super.key,
  });

  final bool Function() canHit;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderScrollDownHitGate(canHit);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderScrollDownHitGate renderObject,
  ) => renderObject.canHit = canHit;
}

class RenderScrollDownHitGate extends RenderProxyBox {
  RenderScrollDownHitGate(this.canHit);

  bool Function() canHit;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      canHit() && super.hitTest(result, position: position);
}

/// Fades [child] in/out by [shown] (180 ms, none with disableAnimations) and
/// ignores taps while hidden.
class ScrollChrome extends StatelessWidget {
  const ScrollChrome({required this.shown, required this.child, super.key});

  final ValueNotifier<bool> shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: shown,
    child: child,
    builder: (context, on, child) => IgnorePointer(
      ignoring: !on,
      child: AnimatedOpacity(
        opacity: on ? 1 : 0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: child,
      ),
    ),
  );
}
