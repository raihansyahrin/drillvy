import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/config/app_env.dart';
import '../features/settings/ui/cubit/settings_cubit.dart';
import '../features/splash/splash_gate.dart';
import '../features/settings/ui/cubit/settings_state.dart';
import 'env_banner_widget.dart';

class DrillingApp extends StatelessWidget {
  const DrillingApp({
    required this.router,
    this.env = const AppEnv(
      name: 'dev',
      appNameSuffix: ' DEV',
      showDebugTools: true,
    ),
    this.showSplash = false,
    super.key,
  });

  final GoRouter router;
  final bool showSplash;
  final AppEnv env;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: state.themeMode,
        locale: state.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeResolutionCallback: (locale, supportedLocales) {
          if (locale != null) {
            for (final supported in supportedLocales) {
              if (supported.languageCode == locale.languageCode) {
                return supported;
              }
            }
          }
          return const Locale('en');
        },
        routerConfig: router,
        builder: (context, child) {
          final brightness = Theme.of(context).brightness;
          final body = EnvBannerWidget(env: env, child: child!);
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.overlayStyleFor(brightness),
            child: showSplash
                // bootstrap already finished before runApp, so ready is done.
                ? SplashGate(ready: Future.value(), child: body)
                : body,
          );
        },
      ),
    );
  }
}
