import 'package:drillvy/core/layout/window_size_helper.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('windowSizeOf', () {
    test('599 is compact', () {
      expect(windowSizeOf(599), equals(WindowSize.compact));
    });

    test('600 is medium', () {
      expect(windowSizeOf(600), equals(WindowSize.medium));
    });

    test('839 is medium', () {
      expect(windowSizeOf(839), equals(WindowSize.medium));
    });

    test('840 is expanded', () {
      expect(windowSizeOf(840), equals(WindowSize.expanded));
    });
  });

  testWidgets('context windowSize reads the width of the window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    late WindowSize seen;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(700, 1000)),
          child: Builder(
            builder: (context) {
              seen = context.windowSize;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(seen, equals(WindowSize.medium));
  });
}
