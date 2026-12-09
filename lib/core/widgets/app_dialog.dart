import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: builder,
  );
}

Future<T?> showAppFullscreenDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showDialog<T>(
    context: context,
    useSafeArea: false,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: builder(dialogContext),
    ),
  );
}

class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.title,
    this.message,
    this.content,
    required this.actions,
    super.key,
  });

  final String title;
  final String? message;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Dialog(
      backgroundColor: tokens.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space24,
        vertical: AppTokens.space24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: tokens.cardBorder, width: 1),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: AppTokens.space12),
              Text(
                message!,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: tokens.textSecondary,
                ),
              ),
            ],
            if (content != null) ...[
              const SizedBox(height: AppTokens.space12),
              content!,
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: AppTokens.space20),
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(height: AppTokens.space8),
                actions[i],
              ],
            ],
          ],
        ),
      ),
    );
  }
}
