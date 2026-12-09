import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/config/app_info.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/header_fade_background.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../data/sample_data_seeder.dart';
import '../cubit/sample_data_cubit.dart';
import '../cubit/sample_data_state.dart';
import '../widgets/language_selector_widget.dart';
import '../widgets/theme_selector_widget.dart';

class SettingsPage extends StatelessWidget {
  SettingsPage({bool? showSampleData, super.key})
    : showSampleData = showSampleData ?? AppInfo.showSampleData;

  /// Shows the Fill and Remove sample data rows. Defaults to non-release builds.
  final bool showSampleData;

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
                  if (showSampleData) ...[
                    const SizedBox(height: AppTokens.space24),
                    AppSectionLabel(l10n.settingsSectionDeveloper),
                    const SizedBox(height: AppTokens.space8),
                    const _SampleDataCard(),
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

enum _SampleAction { seed, remove }

/// Developer card with the two sample data buttons. Buttons keep their size
/// while busy (spinner, no skeleton), so the card height never jumps.
class _SampleDataCard extends StatefulWidget {
  const _SampleDataCard();

  @override
  State<_SampleDataCard> createState() => _SampleDataCardState();
}

class _SampleDataCardState extends State<_SampleDataCard> {
  _SampleAction? _running;

  Future<void> _run(_SampleAction action, Future<void> Function() body) async {
    setState(() => _running = action);
    try {
      await body();
    } finally {
      if (mounted) setState(() => _running = null);
    }
  }

  Future<void> _remove() async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (_) => const _RemoveSamplesDialog(),
    );
    if (confirmed != true || !mounted) return;
    final cubit = context.read<SampleDataCubit>();
    await _run(_SampleAction.remove, cubit.remove);
    if (mounted && cubit.state.status.isLoaded) {
      AppSnackbar.showConfirmation(
        context,
        message: AppLocalizations.of(context).removeSamplesDone,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return AppCard(
      padding: const EdgeInsets.all(AppTokens.space16),
      color: tokens.surfaceRaised,
      showShadow: false,
      child: BlocBuilder<SampleDataCubit, SampleDataState>(
        builder: (context, state) {
          final busy = state.status.isLoading;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: l10n.loadSamples,
                variant: AppButtonVariant.outline,
                fullWidth: true,
                isLoading: _running == _SampleAction.seed,
                onPressed: busy
                    ? null
                    : () => _run(
                        _SampleAction.seed,
                        context.read<SampleDataCubit>().seed,
                      ),
              ),
              const SizedBox(height: AppTokens.space12),
              AppButton(
                label: l10n.removeSamples,
                variant: AppButtonVariant.destructive,
                fullWidth: true,
                isLoading: _running == _SampleAction.remove,
                onPressed: busy ? null : _remove,
              ),
            ],
          );
        },
      ),
    );
  }
}
