import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_limits.dart';
import '../theme/app_tokens.dart';
import 'app_icon.dart';

/// A rounded banner that slides down from the top safe area. It lives in the
/// root overlay, so it survives route changes and never meets the FAB or the
/// nav bar. One banner at a time: a new one replaces the old one.
abstract final class AppSnackbar {
  static OverlayEntry? _current;

  static void show(
    BuildContext context, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    showWithOverlay(
      Overlay.of(context, rootOverlay: true),
      tokens: Theme.of(context).extension<AppTokens>() ?? AppTokens.light,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  /// A small check-mark pill that fades out by itself after 1.2 s and never
  /// takes a tap. For save and submit; errors and Undo keep the banner.
  static void showConfirmation(
    BuildContext context, {
    required String message,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    if (!overlay.mounted) return;
    // Read now: the context may be gone when the overlay builds.
    final tokens = Theme.of(context).extension<AppTokens>() ?? AppTokens.light;
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ConfirmPill(
        tokens: tokens,
        message: message,
        onClosed: () {
          if (_current == entry) _current = null;
          entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  /// Use when the caller's context may be gone before the banner shows
  /// (capture the overlay first, then pop the route).
  static void showWithOverlay(
    OverlayState overlay, {
    required AppTokens tokens,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    if (!overlay.mounted) return;
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Banner(
        tokens: tokens,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
        duration:
            duration ??
            (actionLabel != null
                ? AppLimits.undoDuration
                : AppLimits.infoSnackbarDuration),
        onClosed: () {
          if (_current == entry) _current = null;
          entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }
}

/// Confirmation after a save or submit. Use [AppSnackbar.showConfirmation].
class _ConfirmPill extends StatefulWidget {
  const _ConfirmPill({
    required this.tokens,
    required this.message,
    required this.onClosed,
  });

  final AppTokens tokens;
  final String message;
  final VoidCallback onClosed;

  @override
  State<_ConfirmPill> createState() => _ConfirmPillState();
}

class _ConfirmPillState extends State<_ConfirmPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(AppLimits.confirmationDuration, () async {
      if (mounted) await _pop.reverse();
      widget.onClosed();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final curve = CurvedAnimation(parent: _pop, curve: Curves.easeOutBack);
    // IgnorePointer: the pill never takes a tap, so a fast user keeps going.
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Align(
            alignment: Alignment.topCenter,
            child: FadeTransition(
              opacity: _pop,
              child: ScaleTransition(
                scale: Tween(begin: 0.85, end: 1.0).animate(curve),
                child: Semantics(
                  liveRegion: true,
                  child: Material(
                    color: tokens.cardFill,
                    elevation: 6,
                    shape: StadiumBorder(
                      side: BorderSide(color: tokens.cardBorder),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon(
                            AppIcons.check,
                            size: AppTokens.icon20,
                            color: tokens.submittedAccent,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: tokens.textPrimary),
                            ),
                          ),
                        ],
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
  }
}

class _Banner extends StatefulWidget {
  const _Banner({
    required this.tokens,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.onClosed,
  });

  final AppTokens tokens;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onClosed;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..forward();
  late final Timer _timer = Timer(widget.duration, _close);
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _timer;
  }

  Future<void> _close() async {
    if (_closed) return;
    _closed = true;
    _timer.cancel();
    if (mounted) await _slide.reverse();
    widget.onClosed();
  }

  @override
  void dispose() {
    _timer.cancel();
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final label = widget.actionLabel;
    final onAction = widget.onAction;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, -1.5),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: _slide, curve: Curves.easeOut)),
              child: Dismissible(
                key: const Key('app_snackbar'),
                direction: DismissDirection.up,
                onDismissed: (_) {
                  _closed = true;
                  _timer.cancel();
                  widget.onClosed();
                },
                child: Semantics(
                  liveRegion: true,
                  child: Material(
                    color: tokens.cardFill,
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: tokens.cardBorder),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                widget.message,
                                style: TextStyle(color: tokens.textPrimary),
                              ),
                            ),
                          ),
                          if (label != null && onAction != null)
                            TextButton(
                              key: const Key('app_snackbar_action'),
                              style: TextButton.styleFrom(
                                foregroundColor: tokens.draftAccent,
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: () {
                                onAction();
                                unawaited(_close());
                              },
                              child: Text(label),
                            ),
                        ],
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
  }
}
