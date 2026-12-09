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
                  _SettingsGroup(
                    children: [
                      _SettingsRow(
                        icon: AppIcons.infoCircle,
                        label: l10n.replayGuide,
                        chevron: true,
                        onTap: () =>
                            context.read<SettingsCubit>().replayCoachmarks(),
                      ),
                    ],
                  ),
                  if (env.allowSampleData) ...[
                    const SizedBox(height: AppTokens.space24),
                    AppSectionLabel(l10n.settingsSectionDeveloper),
                    const SizedBox(height: AppTokens.space8),
                    BlocBuilder<SampleDataCubit, SampleDataState>(
                      builder: (context, state) {
                        if (state.status.isLoading) {
                          return const AppCard(
                            padding: EdgeInsets.all(AppTokens.space16),
                            showShadow: false,
                            child: AppSkeletonRows(rowCount: 3),
                          );
                        }
                        return _SettingsGroup(
                          children: [
                            _SettingsRow(
                              icon: AppIcons.plus,
                              label: l10n.loadSamples,
                              onTap: () =>
                                  context.read<SampleDataCubit>().seed(),
                            ),
                            _SettingsRow(
                              icon: AppIcons.trash,
                              label: l10n.removeSamples,
                              danger: true,
                              onTap: () => _removeSamples(context),
                            ),
                          ],
                        );
                      },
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

Future<void> _removeSamples(BuildContext context) async {
  final cubit = context.read<SampleDataCubit>();
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (_) => const _RemoveSamplesDialog(),
  );
  if (confirmed != true || !context.mounted) return;
  await cubit.remove();
  if (context.mounted && cubit.state.status.isLoaded) {
    AppSnackbar.showConfirmation(
      context,
      message: AppLocalizations.of(context).removeSamplesDone,
    );
  }
}

/// Same look as the launcher icon: black base with an orange glow at top left.
/// Uses the app orange token, not the icon master's brand orange (see orange_softer_test).
const _appIconRadius = 18.0;

BoxDecoration _appIconDecoration(AppTokens tokens) => BoxDecoration(
  gradient: RadialGradient(
    center: Alignment.topLeft,
    radius: 1.2,
    colors: [tokens.primary.withValues(alpha: 0.45), const Color(0xFF000000)],
  ),
  borderRadius: BorderRadius.circular(_appIconRadius),
  border: Border.all(color: tokens.border),
);

/// One rounded card holding rows separated by hairline dividers.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppCard(
      padding: EdgeInsets.zero,
      color: tokens.surfaceRaised,
      showShadow: false,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.space24),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent:
                        AppTokens.space16 +
                        AppTokens.icon24 +
                        AppTokens.space16,
                    color: tokens.cardBorder,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.chevron = false,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
            child: Row(
              children: [
                AppIcon(
                  icon,
                  size: AppTokens.icon24,
                  color: danger ? tokens.danger : tokens.primary,
                ),
                const SizedBox(width: AppTokens.space16),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: danger ? tokens.danger : tokens.textPrimary,
                    ),
                  ),
                ),
                if (chevron)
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
    );
  }
}

/// Confirm dialog for removing sample data. Resolves to true when confirmed.
class _RemoveSamplesDialog extends StatelessWidget {
  const _RemoveSamplesDialog();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: l10n.removeSamplesConfirmTitle,
      message: l10n.removeSamplesConfirmBody,
      actions: [
        AppButton(
          label: l10n.removeSamples,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        AppButton(
          label: l10n.cancelAction,
          variant: AppButtonVariant.text,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}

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
              decoration: _appIconDecoration(tokens),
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
