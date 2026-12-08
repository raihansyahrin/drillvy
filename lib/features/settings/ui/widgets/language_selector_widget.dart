import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

class LanguageSelectorWidget extends StatelessWidget {
  const LanguageSelectorWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = [
      (locale: null, label: l10n.system),
      (locale: const Locale('id'), label: 'Bahasa Indonesia'),
      (locale: const Locale('en'), label: 'English'),
    ];
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.language, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                if (state.locale?.languageCode == option.locale?.languageCode)
                  FilledButton.tonal(
                    onPressed: () =>
                        context.read<SettingsCubit>().setLocale(option.locale),
                    child: Text(option.label),
                  )
                else
                  OutlinedButton(
                    onPressed: () =>
                        context.read<SettingsCubit>().setLocale(option.locale),
                    child: Text(option.label),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
