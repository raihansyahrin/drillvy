import 'dart:convert';
import 'dart:io';

import '../config/app_env.dart';

class ErrorLogService {
  ErrorLogService({
    required this.logsDir,
    required this.env,
    required this.appVersion,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Future<Directory> Function() logsDir;
  final AppEnv env;
  final String appVersion;
  final DateTime Function() _clock;
  Future<void> _pending = Future<void>.value();

  Future<void> record(
    Object error,
    StackTrace? stack, {
    String? context,
    String? type,
  }) {
    final write = _pending
        .catchError((Object _) {})
        .then((_) => _write(error, stack, context, type));
    _pending = write;
    return write;
  }

  Future<void> _write(
    Object error,
    StackTrace? stack,
    String? context,
    String? type,
  ) async {
    final directory = await logsDir();
    await directory.create(recursive: true);
    final current = File('${directory.path}/errors.log');
    final message = error.toString();
    final stackText = stack?.toString();
    final entry = {
      'time': _clock().toUtc().toIso8601String(),
      'env': env.name,
      'appVersion': appVersion,
      'type': type ?? error.runtimeType.toString(),
      'message': message.length > 500 ? message.substring(0, 500) : message,
      'stack': stackText != null && stackText.length > 32000
          ? stackText.substring(0, 32000)
          : stackText,
      'context': context,
    };
    final line = '${jsonEncode(entry)}\n';
    if (await current.exists() &&
        await current.length() + utf8.encode(line).length > 512 * 1024) {
      final previous = File('${directory.path}/errors.1.log');
      if (await previous.exists()) await previous.delete();
      await current.rename(previous.path);
    }
    await current.writeAsString(line, mode: FileMode.append);
  }

  Future<List<String>> readAll() async {
    await _pending;
    final file = File('${(await logsDir()).path}/errors.log');
    if (!await file.exists()) return [];
    return file.readAsLines();
  }
}
