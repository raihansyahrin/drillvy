import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_limits.dart';
import '../theme/app_tokens.dart';

abstract final class AppSnackbar {
  static void show(
    BuildContext context, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    final tokens = Theme.of(context).extension<AppTokens>() ?? AppTokens.light;
    showWithMessenger(
      ScaffoldMessenger.of(context),
      tokens: tokens,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void showWithMessenger(
    ScaffoldMessengerState messenger, {
    required AppTokens tokens,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    if (!messenger.mounted) return;
    final effective =
        duration ??
        (actionLabel != null
            ? AppLimits.undoDuration
            : AppLimits.infoSnackbarDuration);
    messenger.hideCurrentSnackBar();
    late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> shown;
    shown = messenger.showSnackBar(
      SnackBar(
        duration: effective,
        showCloseIcon: false,
        persist: false,
        dismissDirection: DismissDirection.horizontal,
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.cardFill,
        shape: StadiumBorder(
          side: BorderSide(color: tokens.cardBorder, width: 1),
        ),
        content: _AutoClose(
          duration: effective,
          onTimeout: () => shown.close(),
          child: Text(message, style: TextStyle(color: tokens.textPrimary)),
        ),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: tokens.draftAccent,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }
}

/// Closes its snackbar after [duration] from the moment it is shown. The
/// scaffold's own timer starts only after the entry animation and not at all
/// for some snackbars with an action. The timer dies with this widget.
class _AutoClose extends StatefulWidget {
  const _AutoClose({
    required this.duration,
    required this.onTimeout,
    required this.child,
  });

  final Duration duration;
  final VoidCallback onTimeout;
  final Widget child;

  @override
  State<_AutoClose> createState() => _AutoCloseState();
}

class _AutoCloseState extends State<_AutoClose> {
  late final Timer _timer = Timer(widget.duration, widget.onTimeout);

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
