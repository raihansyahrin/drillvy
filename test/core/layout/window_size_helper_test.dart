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

  group('useTwoPaneOf', () {
    test('phone portrait is single pane', () {
      expect(useTwoPaneOf(const Size(393, 852)), isFalse);
    });

    test('phone landscape is single pane', () {
      expect(useTwoPaneOf(const Size(914, 411)), isFalse);
      expect(useTwoPaneOf(const Size(852, 393)), isFalse);
    });

    test('tablet portrait under 840 wide is single pane', () {
      expect(useTwoPaneOf(const Size(834, 1194)), isFalse);
    });

    test('tablet portrait 840 wide or more is two pane', () {
      expect(useTwoPaneOf(const Size(1024, 1366)), isTrue);
    });

    test('tablet landscape is two pane', () {
      expect(useTwoPaneOf(const Size(1194, 834)), isTrue);
      expect(useTwoPaneOf(const Size(1366, 1024)), isTrue);
    });
  });

  group('listPaneWidthOf', () {
    test('clamps to 360 at small widths', () {
      expect(listPaneWidthOf(840), equals(360));
    });

    test('is 35% of the width in between', () {
      expect(listPaneWidthOf(1194), closeTo(417.9, 0.01));
    });

    test('clamps to 440 at large widths', () {
      expect(listPaneWidthOf(1366), equals(440));
    });
  });
}
