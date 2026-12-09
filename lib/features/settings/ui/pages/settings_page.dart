import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/header_fade_background.dart';
import '../../../../core/widgets/app_widgets.dart';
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
    final tokens = context.tokens;
    return BlocProvider(
      create: (context) => SampleDataCubit(context.read<SampleDataSeeder>()),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.overlayStyleFor(Theme.of(context).brightness),
        child: Scaffold(
          extendBody: true,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(
              l10n.settings,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
          ),
          body: HeaderFadeBackground(
            child: SafeArea(
              top: true,
              bottom: false,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppTokens.space20,
                  AppTokens.space8,
                  AppTokens.space20,
                  AppNavBar.bottomClearance(context),
                ),
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    color: tokens.surfaceRaised,
                    showShadow: false,
                    child: const ThemeSelectorWidget(),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  AppCard(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    color: tokens.surfaceRaised,
                    showShadow: false,
                    child: const LanguageSelectorWidget(),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  AppCard(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    color: tokens.surfaceRaised,
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (env.allowSampleData) ...[
                          BlocBuilder<SampleDataCubit, SampleDataState>(
                            builder: (context, state) {
                              if (state.status.isLoading) {
                                return const AppSkeletonRows(rowCount: 3);
                              }
                              return AppButton(
                                label: l10n.loadSamples,
                                variant: AppButtonVariant.outline,
                                fullWidth: true,
                                onPressed: () =>
                                    context.read<SampleDataCubit>().seed(),
                              );
                            },
                          ),
                          const SizedBox(height: AppTokens.space8),
                        ],
                        AppButton(
                          label: l10n.replayGuide,
                          variant: AppButtonVariant.outline,
                          fullWidth: true,
                          onPressed: () =>
                              context.read<SettingsCubit>().replayCoachmarks(),
                        ),
                      ],
                    ),
                  ),
                  if (env.showDebugTools) ...[
                    const SizedBox(height: AppTokens.space12),
                    AppCard(
                      padding: EdgeInsets.zero,
                      showShadow: false,
                      onTap: () => context.push('/settings/logs'),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space16,
                            vertical: AppTokens.space12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.errorLogs,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                              AppIcon(
                                AppIcons.navArrowRight,
                                size: AppTokens.icon20,
                                color: tokens.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          bottomNavigationBar: const AppNavBar(
            current: AppNavDestination.settings,
          ),
        ),
      ),
    );
  }
}
