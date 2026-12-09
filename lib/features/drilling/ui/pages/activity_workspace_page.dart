import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../widgets/list_detail_widget.dart';
import 'home_page.dart';

class ActivityWorkspacePage extends StatelessWidget {
  const ActivityWorkspacePage({required this.detail, super.key});

  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;
    return ListDetailWidget(
      list: const HomePage(),
      detail: detail,
      emptyDetail: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.pasteClipboard,
                  size: AppTokens.icon48,
                  color: tokens.textSecondary,
                ),
                const SizedBox(height: AppTokens.space16),
                Text(
                  l10n.coachFab,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
