import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

class ThemeSelectorWidget extends StatelessWidget {
  const ThemeSelectorWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = [
      (mode: ThemeMode.system, label: l10n.system),
      (mode: ThemeMode.light, label: l10n.light),
      (mode: ThemeMode.dark, label: l10n.dark),
    ];
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.theme, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                if (state.themeMode == option.mode)
                  FilledButton.tonal(
                    onPressed: () =>
                        context.read<SettingsCubit>().setThemeMode(option.mode),
                    child: Text(option.label),
                  )
                else
                  OutlinedButton(
                    onPressed: () =>
                        context.read<SettingsCubit>().setThemeMode(option.mode),
                    child: Text(option.label),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
