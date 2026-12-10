import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../l10n/generated/app_localizations.dart';

/// Longest date text that fits one line: full, then short month, then short weekday.
///
/// Example en: "Thursday, 10 December 2026", "Thursday, 10 Dec 2026", "Thu, 10 Dec 2026".
String formatDetailDate(
  String localeName,
  DateTime date,
  double maxWidth,
  TextStyle style, {
  TextScaler textScaler = TextScaler.noScaling,
}) {
  for (final pattern in const ['EEEE, d MMMM y', 'EEEE, d MMM y']) {
    final text = DateFormat(pattern, localeName).format(date);
    if (_width(text, style, textScaler) <= maxWidth) return text;
  }
  return DateFormat('EEE, d MMM y', localeName).format(date);
}

double _width(String text, TextStyle style, TextScaler textScaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: 1,
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// One-line date text that picks the longest form fitting its width.
class DetailDateText extends StatelessWidget {
  const DetailDateText({required this.date, required this.style, super.key});

  final DateTime date;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final localeName = AppLocalizations.of(context).localeName;
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        formatDetailDate(
          localeName,
          date,
          constraints.maxWidth,
          effective,
          textScaler: scaler,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}
