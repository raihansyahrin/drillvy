import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_tokens.dart';
import 'app_card.dart';

class AppSkeletonScope extends StatefulWidget {
  const AppSkeletonScope({required this.child, super.key});

  final Widget child;

  @override
  State<AppSkeletonScope> createState() => _AppSkeletonScopeState();
}

class _AppSkeletonScopeState extends State<AppSkeletonScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AppSkeletonInherited(controller: _controller, child: widget.child);
  }
}

class _AppSkeletonInherited extends InheritedNotifier<AnimationController> {
  const _AppSkeletonInherited({
    required AnimationController controller,
    required super.child,
  }) : super(notifier: controller);
}

class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    this.width,
    required this.height,
    this.borderRadius = AppTokens.radius8,
    this.isCircle = false,
    super.key,
  });

  final double? width;
  final double height;
  final double borderRadius;
  final bool isCircle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final animation = disableAnimations
        ? null
        : context
              .dependOnInheritedWidgetOfExactType<_AppSkeletonInherited>()
              ?.notifier;

    final baseColor = tokens.fieldFill;
    final highlightColor = isDark
        ? Color.lerp(tokens.fieldFill, Colors.white, 0.14)!
        : Color.lerp(tokens.fieldFill, Colors.white, 0.65)!;

    return RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _AppSkeletonPainter(
            animation: animation,
            baseColor: baseColor,
            highlightColor: highlightColor,
            borderRadius: borderRadius,
            isCircle: isCircle,
          ),
        ),
      ),
    );
  }
}

class _AppSkeletonPainter extends CustomPainter {
  const _AppSkeletonPainter({
    required this.animation,
    required this.baseColor,
    required this.highlightColor,
    required this.borderRadius,
    required this.isCircle,
  }) : super(repaint: animation);

  final Animation<double>? animation;
  final Color baseColor;
  final Color highlightColor;
  final double borderRadius;
  final bool isCircle;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint();
    final t = animation?.value ?? 0.0;
    if (animation != null && size.width > 0) {
      final slide = -1.0 + t * 2.0;
      paint.shader = ui.Gradient.linear(
        Offset(size.width * (slide - 0.5), 0),
        Offset(size.width * (slide + 1.5), 0),
        [baseColor, highlightColor, baseColor],
        const [0.0, 0.5, 1.0],
      );
    } else {
      paint.color = baseColor;
    }

    if (isCircle) {
      final radius = size.shortestSide / 2;
      canvas.drawCircle(rect.center, radius, paint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(borderRadius)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_AppSkeletonPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.highlightColor != highlightColor ||
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.isCircle != isCircle;
}

class AppSkeletonCard extends StatelessWidget {
  const AppSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space20,
        vertical: AppTokens.space4,
      ),
      child: AppCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Row(
              children: [
                AppSkeleton(
                  width: 96,
                  height: 24,
                  borderRadius: AppTokens.radius8,
                ),
                Spacer(),
                AppSkeleton(
                  width: 52,
                  height: 14,
                  borderRadius: AppTokens.radius8,
                ),
              ],
            ),
            SizedBox(height: AppTokens.space12),
            Row(
              children: [
                AppSkeleton(
                  width: 88,
                  height: 14,
                  borderRadius: AppTokens.radius8,
                ),
                SizedBox(width: AppTokens.space12),
                AppSkeleton(
                  width: 72,
                  height: 14,
                  borderRadius: AppTokens.radius8,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    this.itemCount = 4,
    this.topPadding = AppTokens.space12,
    this.bottomPadding = 0,
    super.key,
  });

  final int itemCount;
  final double topPadding;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      label: l10n.loading,
      excludeSemantics: true,
      child: AppSkeletonScope(
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(top: topPadding, bottom: bottomPadding),
          itemCount: itemCount,
          itemBuilder: (context, index) => const AppSkeletonCard(),
        ),
      ),
    );
  }
}

class AppSkeletonPill extends StatelessWidget {
  const AppSkeletonPill({this.width = 24, this.height = 14, super.key});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      label: l10n.loading,
      excludeSemantics: true,
      child: AppSkeleton(
        width: width,
        height: height,
        borderRadius: height / 2,
      ),
    );
  }
}

class AppSkeletonRows extends StatelessWidget {
  const AppSkeletonRows({this.rowCount = 3, super.key});

  final int rowCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      label: l10n.loading,
      excludeSemantics: true,
      child: AppSkeletonScope(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rowCount; i++) ...[
              if (i > 0) const SizedBox(height: AppTokens.space8),
              const AppSkeleton(height: 16, borderRadius: AppTokens.radius8),
            ],
          ],
        ),
      ),
    );
  }
}
