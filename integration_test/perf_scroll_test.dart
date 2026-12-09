import 'package:drillvy/app/bootstrap.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Frame timing for scrolling Home and the new-activity form on a real device.
/// Run: flutter drive --profile --flavor dev -d DEVICE_ID
///   --driver=test_driver/perf_driver.dart
///   --target=integration_test/perf_scroll_test.dart
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final report = <String, Object>{};
  binding.reportData = report;
  Future<void> collect(String name, Future<void> Function() action) async {
    final totals = <double>[];
    void onTimings(List<FrameTiming> t) =>
        totals.addAll(t.map((f) => f.totalSpan.inMicroseconds / 1000));
    SchedulerBinding.instance.addTimingsCallback(onTimings);
    await action();
    await Future<void>.delayed(const Duration(seconds: 1));
    SchedulerBinding.instance.removeTimingsCallback(onTimings);
    totals.sort();
    double p(double q) => totals[((totals.length - 1) * q).round()];
    report[name] = {
      'frames': totals.length,
      'p50_ms': p(0.5),
      'p90_ms': p(0.9),
      'p99_ms': p(0.99),
      'max_ms': totals.last,
      'over_16_7ms': totals.where((x) => x > 16.7).length,
    };
  }

  testWidgets('scroll home and form', (tester) async {
    await tester.pumpWidget(await bootstrap());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    final home = find.byType(Scrollable).first;
    await collect('home_scroll', () async {
      for (var i = 0; i < 4; i++) {
        await tester.fling(home, const Offset(0, -600), 1500);
        await tester.pumpAndSettle();
        await tester.fling(home, const Offset(0, 600), 1500);
        await tester.pumpAndSettle();
      }
    });
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final form = find.byType(Scrollable).first;
    await collect('form_scroll', () async {
      for (var i = 0; i < 4; i++) {
        await tester.fling(form, const Offset(0, -600), 1500);
        await tester.pumpAndSettle();
        await tester.fling(form, const Offset(0, 600), 1500);
        await tester.pumpAndSettle();
      }
    });
  });
}
