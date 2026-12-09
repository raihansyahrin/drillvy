import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'core/services/error_log_service.dart';
import 'injection_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Card dates use DateFormat with 'id'; intl needs its locale data first.
  await initializeDateFormatting('id');
  // Not awaited: the platform call took ~1.8 s on the phone (round 5b, 26).
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  await initializeDependencies();
  _logErrors(sl<ErrorLogService>());
  runApp(await buildApp());
}

void _logErrors(ErrorLogService log) {
  Future<void> record(Object error, StackTrace? stack, String context) async {
    try {
      await log.record(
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
    unawaited(record(details.exception, details.stack, 'flutter'));
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled ${error.runtimeType}');
    unawaited(record(error, stack, 'platform'));
    return true;
  };
}
