import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Shimmer shaped like the form: progress header plus four field blocks.
class FormSkeleton extends StatelessWidget {
  const FormSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      label: l10n.loading,
      excludeSemantics: true,
      child: AppSkeletonScope(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space20,
            AppTokens.space8,
            AppTokens.space20,
            AppTokens.space24,
          ),
          children: const [
            AppSkeleton(
              width: 120,
              height: 14,
              borderRadius: AppTokens.radius8,
            ),
            SizedBox(height: AppTokens.space12),
            // Radius 2-3 dp: tiny bar/indicator corner, no token.
            AppSkeleton(height: 6, borderRadius: 3),
            SizedBox(height: AppTokens.space16),
            AppSkeleton(height: 72, borderRadius: AppTokens.radius16),
            SizedBox(height: AppTokens.space12),
            AppSkeleton(height: 96, borderRadius: AppTokens.radius24),
            SizedBox(height: AppTokens.space12),
            AppSkeleton(height: 96, borderRadius: AppTokens.radius24),
            SizedBox(height: AppTokens.space12),
            AppSkeleton(height: 96, borderRadius: AppTokens.radius24),
          ],
        ),
      ),
    );
  }
}

/// Generic message for an empty or failed form load. [onRetry] adds a retry button.
class FormStatusMessage extends StatelessWidget {
  const FormStatusMessage({this.onRetry, super.key});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Text(
      l10n.errorGeneric,
      style: TextStyle(color: tokens.textPrimary),
    );
    final retry = onRetry;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: retry == null
            ? text
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  text,
                  const SizedBox(height: 16),
                  AppButton(label: l10n.retry, onPressed: retry),
                ],
              ),
      ),
    );
  }
}
