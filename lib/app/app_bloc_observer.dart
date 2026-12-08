import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/resources/app_failure.dart';
import '../core/services/error_log_service.dart';

class AppBlocObserver extends BlocObserver {
  AppBlocObserver(this._errorLog);

  final ErrorLogService _errorLog;

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    final code = error is AppFailure
        ? error.code.name
        : error.runtimeType.toString();
    unawaited(
      _errorLog
          .record(
            code,
            null,
            context: bloc.runtimeType.toString(),
            type: error.runtimeType.toString(),
          )
          .catchError((Object logError) {
            debugPrint('Error log failed: $logError');
          }),
    );
    super.onError(bloc, error, stackTrace);
  }
}
