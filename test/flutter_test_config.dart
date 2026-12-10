import 'dart:async';
import 'dart:io';

import 'package:drillvy/injection_container.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoNetworkHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    throw StateError('network call');
  }
}

// Font loading for golden tests comes back with Task 13 (deferred to wave O).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _NoNetworkHttpOverrides();
  // Each test starts with an empty service locator.
  setUp(() async => sl.reset());
  await testMain();
}
