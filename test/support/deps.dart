import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/services/error_log_service.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/app/app.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/sample_data_cubit.dart';
import 'package:drillvy/injection_container.dart';
import 'package:flutter/widgets.dart';

/// One dependency for a test, put in `sl` by [DepsScope].
class Dep<T extends Object> {
  const Dep(this.value);
  final T value;
  void register() => sl.registerSingleton<T>(value);
}

/// Test stand-in for `MultiRepositoryProvider`: registers [deps] in `sl`
/// before its child builds. Also registers the cubits that need them.
class DepsScope extends StatefulWidget {
  const DepsScope({required this.deps, required this.child, super.key});
  final List<Dep<Object>> deps;
  final Widget child;

  @override
  State<DepsScope> createState() => _DepsScopeState();
}

class _DepsScopeState extends State<DepsScope> {
  @override
  void initState() {
    super.initState();
    registerDeps(widget.deps);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void registerDeps(List<Dep<Object>> deps) {
  sl.allowReassignment = true;
  for (final dep in deps) {
    dep.register();
  }
  if (sl.isRegistered<DrillingRepository>() &&
      sl.isRegistered<SensorService>() &&
      sl.isRegistered<ImageService>()) {
    sl.registerFactory<ActivityFormCubit>(
      () => ActivityFormCubit(sl(), sl(), sl()),
    );
  }
  if (sl.isRegistered<SampleDataSeeder>()) {
    sl.registerFactory<SampleDataCubit>(() => SampleDataCubit(sl()));
  }
}

/// Old `bootstrap` for tests: fresh `sl`, real defaults unless overridden.
Future<Widget> bootstrap({
  AppDatabase? db,
  SettingsService? settings,
  SensorService? sensors,
  ImageService? images,
  ErrorLogService? errorLog,
}) async {
  await sl.reset();
  await initializeDependencies(
    db: db,
    settings: settings,
    sensors: sensors,
    images: images,
    errorLog: errorLog,
  );
  return buildApp();
}
