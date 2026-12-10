import 'dart:async';

import 'package:flutter/material.dart';

/// Scroll state of the activity form: header show/hide, bottom fade,
/// scroll-down arrow and the submit-button position. The page owns one.
class FormScrollController {
  FormScrollController(this._context) {
    scrollController
      ..addListener(_updateBottomFade)
      ..addListener(_onHeaderScroll);
  }

  final BuildContext _context;
  final ScrollController scrollController = ScrollController();
  // Shown at offset 0 and on scroll up; hidden on scroll down and 1.5 s after
  // an upward scroll stops.
  final ValueNotifier<bool> headerShown = ValueNotifier<bool>(true);
  final ValueNotifier<bool> showBottomFade = ValueNotifier<bool>(false);
  final ValueNotifier<bool> showScrollDown = ValueNotifier<bool>(false);
  final GlobalKey submitKey = GlobalKey();

  double _lastOffset = 0;
  double _upTravel = 0;
  bool _programmaticScroll = false;
  Timer? _headerHideTimer;
  // Read live at hit-test time, so a tap right after a scroll never hits a
  // hidden or stale arrow.
  bool _scrollDownActive = false;
  double? _submitTop;
  double _submitHeight = 0;
  double _pixelsAtMeasure = 0;
  bool _bottomFadeScheduled = false;

  /// Whether a tap on the scroll-down arrow area reaches the arrow.
  bool canHitScrollDown() => _scrollDownActive && headerShown.value;

  void dispose() {
    _headerHideTimer?.cancel();
    scrollController
      ..removeListener(_updateBottomFade)
      ..removeListener(_onHeaderScroll)
      ..dispose();
    headerShown.dispose();
    showBottomFade.dispose();
    showScrollDown.dispose();
  }

  void _showHeaderTemporarily() {
    headerShown.value = true;
    _headerHideTimer?.cancel();
    if (scrollController.hasClients && scrollController.offset > 0) {
      _headerHideTimer = Timer(const Duration(milliseconds: 1500), () {
        if (scrollController.hasClients && scrollController.offset > 0) {
          headerShown.value = false;
        }
      });
    }
  }

  void _onHeaderScroll() {
    if (!scrollController.hasClients) return;
    final pos = scrollController.position;
    final delta = pos.pixels - _lastOffset;
    _lastOffset = pos.pixels;
    if (pos.pixels <= 0) {
      _headerHideTimer?.cancel();
      _upTravel = 0;
      headerShown.value = true;
    } else if (_programmaticScroll) {
      return;
    } else if (delta > 0) {
      _upTravel = 0;
      _headerHideTimer?.cancel();
      headerShown.value = false;
    } else if (delta < 0 && pos.pixels < pos.maxScrollExtent) {
      _upTravel -= delta;
      if (_upTravel > 8) _showHeaderTemporarily();
    }
  }

  void _updateBottomFade() {
    if (!_context.mounted || !scrollController.hasClients) return;
    final pos = scrollController.position;
    final shouldShow =
        pos.maxScrollExtent > 0 && pos.pixels < pos.maxScrollExtent - 4;
    if (showBottomFade.value != shouldShow) {
      showBottomFade.value = shouldShow;
    }
    // The arrow must never cover the Submit button it would hide.
    final showArrow = shouldShow && !_submitInArrowZone();
    _scrollDownActive = showArrow;
    if (showScrollDown.value != showArrow) {
      showScrollDown.value = showArrow;
    }
  }

  // Measured after layout; scrolling only moves it, so the current position
  // is derived from the pixels at measurement. Keeps the check in sync with
  // the scroll listener, without waiting a frame.
  void _measureSubmit() {
    final box = submitKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      _submitTop = null;
      return;
    }
    _submitTop = box.localToGlobal(Offset.zero).dy;
    _submitHeight = box.size.height;
    _pixelsAtMeasure = scrollController.hasClients
        ? scrollController.position.pixels
        : 0;
  }

  bool _submitInArrowZone() {
    final top0 = _submitTop;
    if (top0 == null || !scrollController.hasClients) return false;
    final top = top0 - (scrollController.position.pixels - _pixelsAtMeasure);
    final bottom = top + _submitHeight;
    final viewportHeight = MediaQuery.sizeOf(_context).height;
    // Arrow occupies the bottom 80 dp (24 dp inset + 56 dp tap area).
    return top < viewportHeight && bottom > viewportHeight - 80;
  }

  void scheduleBottomFadeUpdate() {
    if (_bottomFadeScheduled) return;
    _bottomFadeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bottomFadeScheduled = false;
      _measureSubmit();
      _updateBottomFade();
    });
  }

  void scrollToBottom() {
    if (!scrollController.hasClients) return;
    final max = scrollController.position.maxScrollExtent;
    if (MediaQuery.maybeDisableAnimationsOf(_context) ?? false) {
      scrollController.jumpTo(max);
    } else {
      unawaited(
        scrollController.animateTo(
          max,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  /// Scrolls [target] into view without toggling the header, then shows it.
  void revealField(BuildContext target) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(_context) ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (target.mounted) {
        _programmaticScroll = true;
        await Scrollable.ensureVisible(
          target,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 250),
          alignment: 0.1,
        );
        _programmaticScroll = false;
        if (!_context.mounted) return;
        if (scrollController.hasClients) {
          _lastOffset = scrollController.offset;
        }
        _showHeaderTemporarily();
      }
    });
  }
}
