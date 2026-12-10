import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

class LanguageSelectorWidget extends StatelessWidget {
  const LanguageSelectorWidget({super.key});

  String _labelFor(Locale? locale, AppLocalizations l10n) =>
      switch (locale?.languageCode) {
        'id' => 'Bahasa Indonesia',
        'en' => 'English',
        _ => l10n.system,
      };

  Future<void> _openSheet(BuildContext context, Locale? current) async {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    const options = <Locale?>[null, Locale('id'), Locale('en')];

    final picked = await showAppSheet<(bool picked, Locale? locale)>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        title: l10n.language,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTokens.space8),
              Builder(
                builder: (context) {
                  final selected =
                      options[i]?.languageCode == current?.languageCode;
                  return Material(
                    color: selected ? tokens.fieldFill : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radius16),
                      side: BorderSide(
                        color: selected ? tokens.primary : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: InkWell(
                      onTap: () =>
                          Navigator.of(sheetContext).pop((true, options[i])),
                      borderRadius: BorderRadius.circular(AppTokens.radius16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 64),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space16,
                            vertical: AppTokens.space12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _labelFor(options[i], l10n),
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: selected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                              if (selected)
                                AppIcon(
                                  AppIcons.check,
                                  size: AppTokens.icon20,
                                  color: tokens.primary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
    if (picked != null && picked.$1 && context.mounted) {
      await context.read<SettingsCubit>().setLocale(picked.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final label = _labelFor(state.locale, l10n);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSectionLabel(l10n.language),
            const SizedBox(height: AppTokens.space12),
            Semantics(
              label: l10n.language,
              value: label,
              button: true,
              child: Material(
                color: tokens.fieldFill,
                borderRadius: BorderRadius.circular(AppTokens.radius16),
                child: InkWell(
                  onTap: () => _openSheet(context, state.locale),
                  borderRadius: BorderRadius.circular(AppTokens.radius16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 58),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space20,
                        vertical: AppTokens.space12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.space8),
                          AppIcon(
                            AppIcons.navArrowDown,
                            size: AppTokens.icon20,
                            color: tokens.textSecondary,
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
      },
    );
  }
}
