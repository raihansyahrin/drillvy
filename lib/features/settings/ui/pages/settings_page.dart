import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/config/app_info.dart';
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
          body: HeaderFadeBackground(
            child: SafeArea(
              bottom: false,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppTokens.space24,
                  AppTokens.space12,
                  AppTokens.space24,
                  AppNavBar.bottomClearance(context),
                ),
                children: [
                  Text(
                    l10n.settings,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: settingsTitleStyle(tokens),
                  ),
                  const SizedBox(height: AppTokens.space16),
                  const _HeroCard(),
                  const SizedBox(height: AppTokens.space24),
                  AppSectionLabel(l10n.settingsSectionAppearance),
                  const SizedBox(height: AppTokens.space8),
                  AppCard(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    color: tokens.surfaceRaised,
                    showShadow: false,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ThemeSelectorWidget(),
                        _CardDivider(),
                        LanguageSelectorWidget(),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space24),
                  AppSectionLabel(l10n.settingsSectionHelp),
                  const SizedBox(height: AppTokens.space8),
                  AppCard(
                    padding: const EdgeInsets.all(AppTokens.space16),
                    color: tokens.surfaceRaised,
                    showShadow: false,
                    child: AppButton(
                      label: l10n.replayGuide,
                      variant: AppButtonVariant.outline,
                      fullWidth: true,
                      onPressed: () =>
                          context.read<SettingsCubit>().replayCoachmarks(),
                    ),
                  ),
                  if (env.allowSampleData) ...[
                    const SizedBox(height: AppTokens.space24),
                    AppSectionLabel(l10n.settingsSectionDeveloper),
                    const SizedBox(height: AppTokens.space8),
                    AppCard(
                      padding: const EdgeInsets.all(AppTokens.space16),
                      color: tokens.surfaceRaised,
                      showShadow: false,
                      child: BlocBuilder<SampleDataCubit, SampleDataState>(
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

/// Same style as the Home page title ("Aktivitas" in home_page.dart).
TextStyle settingsTitleStyle(AppTokens tokens) => TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.bold,
  letterSpacing: -0.5,
  color: tokens.textPrimary,
  height: 1.15,
);

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space16),
      child: Divider(height: 1, color: context.tokens.cardBorder),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return MergeSemantics(
      child: AppCard(
        padding: const EdgeInsets.all(AppTokens.space16),
        showShadow: false,
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tokens.surfaceRaised,
                borderRadius: BorderRadius.circular(AppTokens.space20),
                border: Border.all(color: tokens.cardBorder),
              ),
              child: Image.asset(
                'assets/brand/logo.png',
                width: 56,
                height: 56,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppInfo.name,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.settingsTagline,
                    style: TextStyle(fontSize: 14, color: tokens.textSecondary),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppTokens.space12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space8,
                        vertical: AppTokens.space4,
                      ),
                      child: Text(
                        l10n.settingsVersion(
                          '${AppInfo.version} (${AppInfo.build})',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
