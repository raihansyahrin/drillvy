import 'dart:ui';

import 'package:drillvy/features/drilling/ui/widgets/sensor_axes_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

BubbleLevelPainter _painter({double? x, double? y}) => BubbleLevelPainter(
  x: x,
  y: y,
  ringColor: Colors.grey,
  tickColor: Colors.black,
  bubbleColor: Colors.blue,
  levelColor: Colors.green,
);

void _paint(BubbleLevelPainter painter) {
  final recorder = PictureRecorder();
  painter.paint(Canvas(recorder), const Size(100, 100));
  recorder.endRecording().dispose();
}

void main() {
  group('BubbleLevelPainter', () {
    test('paints the ring with no reading', () => _paint(_painter()));

    test('paints a level bubble near the center', () {
      _paint(_painter(x: 0.1, y: 0.1));
    });

    test('paints an off-center bubble', () => _paint(_painter(x: 2, y: -2)));

    test('repaints only when an input changes', () {
      final base = _painter(x: 1, y: 1);
      expect(base.shouldRepaint(_painter(x: 1, y: 1)), isFalse);
      expect(base.shouldRepaint(_painter(x: 2, y: 1)), isTrue);
      expect(base.shouldRepaint(_painter(x: 1, y: 2)), isTrue);
      final other = BubbleLevelPainter(
        x: 1,
        y: 1,
        ringColor: Colors.red,
        tickColor: Colors.black,
        bubbleColor: Colors.blue,
        levelColor: Colors.green,
      );
      expect(base.shouldRepaint(other), isTrue);
    });
  });
}
