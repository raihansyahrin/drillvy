import 'package:flutter/material.dart';

import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import 'home_page.dart';

class ActivityWorkspacePage extends StatelessWidget {
  const ActivityWorkspacePage({required this.detail, super.key});

  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;
    // ponytail: inline Row; list pane is 35% of the width, clamped to 360..440 dp.
    return Row(
      children: [
        SizedBox(
          width: listPaneWidthOf(MediaQuery.sizeOf(context).width),
          child: const HomePage(),
        ),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child:
                detail ??
                Scaffold(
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
          ),
        ),
      ],
    );
  }
}
