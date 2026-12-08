import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/generated/app_localizations.dart';

class OfflineNoticeWidget extends StatelessWidget {
  const OfflineNoticeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.offlineChipBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.offline_pin_outlined, color: tokens.offlineChipFg),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.offlineNotice,
                style: TextStyle(color: tokens.offlineChipFg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
