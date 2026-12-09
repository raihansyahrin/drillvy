import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/config/app_env.dart';

import '../../data/sample_data_seeder.dart';
import '../cubit/sample_data_cubit.dart';
import '../cubit/sample_data_state.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/language_selector_widget.dart';
import '../widgets/theme_selector_widget.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    this.env = const AppEnv(
      name: 'dev',
      appNameSuffix: ' DEV',
      showDebugTools: true,
    ),
    super.key,
  });

  final AppEnv env;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) => SampleDataCubit(context.read<SampleDataSeeder>()),
      child: Scaffold(
        extendBody: true,
        appBar: AppBar(title: Text(l10n.settings)),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            AppNavBar.bottomClearance(context),
          ),
          children: [
            const ThemeSelectorWidget(),
            const SizedBox(height: 16),
            const LanguageSelectorWidget(),
            const SizedBox(height: 24),
            BlocBuilder<SampleDataCubit, SampleDataState>(
              builder: (context, state) => OutlinedButton(
                onPressed: state.status.isLoading
                    ? null
                    : () => context.read<SampleDataCubit>().seed(),
                child: Text(l10n.loadSamples),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.read<SettingsCubit>().replayCoachmarks(),
              child: Text(l10n.replayGuide),
            ),
            if (env.showDebugTools)
              ListTile(
                title: Text(l10n.errorLogs),
                onTap: () => context.push('/settings/logs'),
              ),
          ],
        ),
        bottomNavigationBar: const AppNavBar(
          current: AppNavDestination.settings,
        ),
      ),
    );
  }
}
