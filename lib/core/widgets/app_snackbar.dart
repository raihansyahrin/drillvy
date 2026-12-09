import 'package:flutter/material.dart';

import '../constants/app_limits.dart';
import '../theme/app_tokens.dart';

abstract final class AppSnackbar {
  static void show(
    BuildContext context, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = AppLimits.undoDuration,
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
    Duration duration = AppLimits.undoDuration,
  }) {
    if (!messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: tokens.cardFill,
          shape: StadiumBorder(
            side: BorderSide(color: tokens.cardBorder, width: 1),
          ),
          content: Text(
            message,
            style: TextStyle(color: tokens.textPrimary),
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
