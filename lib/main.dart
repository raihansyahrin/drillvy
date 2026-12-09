import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';

import 'core/config/app_env.dart';
import 'core/config/app_info.dart';
import 'core/services/error_log_service.dart';

import 'app/bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Card dates use DateFormat with 'id'; intl needs its locale data first.
  await initializeDateFormatting('id');
  // Not awaited: the platform call took ~1.8 s on the phone (round 5b, 26).
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  final errorLog = ErrorLogService(
    logsDir: () async =>
        Directory('${(await getApplicationDocumentsDirectory()).path}/logs'),
    env: AppEnv.fromEnvironment(),
    appVersion: AppInfo.full,
  );
  Future<void> recordSafely(
    Object error,
    StackTrace? stack,
    String context,
  ) async {
    try {
      await errorLog.record(
        error.runtimeType.toString(),
        stack,
        context: context,
        type: error.runtimeType.toString(),
      );
    } catch (_) {
      debugPrint('Could not write local error log');
    }
  }

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    unawaited(recordSafely(details.exception, details.stack, 'flutter'));
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled ${error.runtimeType}');
    unawaited(recordSafely(error, stack, 'platform'));
    return true;
  };
  runApp(await bootstrap(errorLog: errorLog));
}
