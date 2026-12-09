import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';

class OfflineNoticeWidget extends StatelessWidget {
  const OfflineNoticeWidget({this.submitted = false, this.caption, super.key});

  /// Online (submitted) tab uses the read-only copy; Offline uses drafts copy.
  final bool submitted;

  /// Optional caption shown inside the pill next to the info icon.
  final String? caption;

  Future<void> _showInfoSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return showAppSheet<void>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        title: l10n.offlineInfoTitle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              submitted ? l10n.submittedInfoBody : l10n.offlineInfoBody,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppTokens.space20),
            AppButton(
              label: l10n.understood,
              fullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Semantics(
      label: l10n.infoButtonLabel,
      button: true,
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => _showInfoSheet(context),
        radius: AppTokens.radius28,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.space8),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space12,
                ),
                decoration: BoxDecoration(
                  color: tokens.fieldFill,
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.infoCircle,
                      size: AppTokens.icon20,
                      color: tokens.offlineChipFg,
                    ),
                    if (caption case final label?) ...[
                      const SizedBox(width: AppTokens.space8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
