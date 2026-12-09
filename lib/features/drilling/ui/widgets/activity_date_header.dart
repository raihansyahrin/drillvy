import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/header_fade_background.dart';
import '../../../../core/widgets/app_widgets.dart';

/// Pinned sliver header for a date group. Flutter 3.44 has no SliverPinnedHeader
/// widget, so this is SliverPersistentHeader(pinned: true) with a fixed extent.
class ActivityDateHeaderDelegate extends SliverPersistentHeaderDelegate {
  const ActivityDateHeaderDelegate(this.label);

  static const double extent = 36;

  final String label;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ActivityDateHeader(label: label);
  }

  @override
  bool shouldRebuild(ActivityDateHeaderDelegate oldDelegate) =>
      oldDelegate.label != label;
}

/// Sticky date label for a group of home list cards. Opaque, no blur, so cards
/// slide under it cheaply and never ghost through the text. The background is
/// the scaffold colour plus the page's header fade, painted at the header's
/// own screen position so a pinned header matches the page behind it.
class ActivityDateHeader extends StatelessWidget {
  const ActivityDateHeader({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      header: true,
      child: SizedBox(
        height: 36,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _HeaderFadeBackdrop(
              color: Theme.of(context).scaffoldBackgroundColor,
              linear: HeaderFadeLayer.linearFor(tokens),
              radial: HeaderFadeLayer.radialFor(tokens),
              pageWidth: MediaQuery.sizeOf(context).width,
              fadeHeight: HeaderFadeBackground.fadeHeight,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space20,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppSectionLabel(label),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderFadeBackdrop extends LeafRenderObjectWidget {
  const _HeaderFadeBackdrop({
    required this.color,
    required this.linear,
    required this.radial,
    required this.pageWidth,
    required this.fadeHeight,
  });

  final Color color;
  final LinearGradient linear;
  final RadialGradient radial;
  final double pageWidth;
  final double fadeHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeaderFadeBackdrop(
        color: color,
        linear: linear,
        radial: radial,
        pageWidth: pageWidth,
        fadeHeight: fadeHeight,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHeaderFadeBackdrop renderObject,
  ) {
    renderObject
      ..color = color
      ..linear = linear
      ..radial = radial
      ..pageWidth = pageWidth
      ..fadeHeight = fadeHeight;
  }
}

/// Paints the scaffold colour, then the page's fade layers. The page layers
/// live at global (0, 0) with size pageWidth x fadeHeight, so they are shifted
/// by this box's global origin and clipped to the box.
class _RenderHeaderFadeBackdrop extends RenderBox {
  _RenderHeaderFadeBackdrop({
    required this._color,
    required this._linear,
    required this._radial,
    required this._pageWidth,
    required this._fadeHeight,
  });

  Color _color;
  set color(Color value) {
    if (_color == value) return;
    _color = value;
    markNeedsPaint();
  }

  LinearGradient _linear;
  set linear(LinearGradient value) {
    if (_linear == value) return;
    _linear = value;
    markNeedsPaint();
  }

  RadialGradient _radial;
  set radial(RadialGradient value) {
    if (_radial == value) return;
    _radial = value;
    markNeedsPaint();
  }

  double _pageWidth;
  set pageWidth(double value) {
    if (_pageWidth == value) return;
    _pageWidth = value;
    markNeedsPaint();
  }

  double _fadeHeight;
  set fadeHeight(double value) {
    if (_fadeHeight == value) return;
    _fadeHeight = value;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  void performResize() {
    size = constraints.biggest;
  }

  @override
  bool hitTestSelf(Offset position) => false;

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final rect = offset & size;
    canvas.drawRect(rect, Paint()..color = _color);

    // Global top-left of the box. Read every paint, so a scrolling sliver
    // header picks up its new position on each frame.
    final origin = localToGlobal(Offset.zero);
    final page = Rect.fromLTWH(
      offset.dx - origin.dx,
      offset.dy - origin.dy,
      _pageWidth,
      _fadeHeight,
    );
    if (!page.overlaps(rect)) return;

    canvas.save();
    canvas.clipRect(rect);
    canvas.drawRect(page, Paint()..shader = _linear.createShader(page));
    canvas.drawRect(page, Paint()..shader = _radial.createShader(page));
    canvas.restore();
  }
}
