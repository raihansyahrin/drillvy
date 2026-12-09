import 'package:equatable/equatable.dart';

class AppEnv extends Equatable {
  const AppEnv({
    required this.name,
    required this.appNameSuffix,
    required this.showDebugTools,
  });

  factory AppEnv.fromEnvironment() => const AppEnv(
    name: String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
    appNameSuffix: String.fromEnvironment(
      'APP_NAME_SUFFIX',
      defaultValue: ' DEV',
    ),
    showDebugTools: bool.fromEnvironment(
      'SHOW_DEBUG_TOOLS',
      defaultValue: true,
    ),
  );

  final String name;
  final String appNameSuffix;
  final bool showDebugTools;

  bool get isProd => name == 'prod';

  /// Sample data buttons exist in dev builds only, never in staging or prod.
  bool get allowSampleData => name == 'dev';

  @override
  List<Object?> get props => [name, appNameSuffix, showDebugTools];
}
