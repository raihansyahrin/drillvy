import '../../data/models/drilling_activity_model.dart';

/// Date buckets for the home list headers. Pure Dart, no widgets, no locale.
enum DateGroupKind { today, yesterday, last7, last30, month }

class DateGroup {
  const DateGroup(this.kind, this.items, {this.month});

  final DateGroupKind kind;

  /// First day of the calendar month. Set only for [DateGroupKind.month].
  final DateTime? month;

  /// Items in their original order.
  final List<DrillingActivityModel> items;
}

/// Buckets [items] by activity date. Falls back to `updatedAt` when the date
/// is missing. Newest first: Today, Yesterday, 2-7 days ago, 8-30 days ago,
/// then one group per calendar month (newest month first). Dates in the
/// future count as Today. [newestFirst] false reverses the bucket order.
List<DateGroup> groupByDate(
  List<DrillingActivityModel> items,
  DateTime now, {
  bool newestFirst = true,
}) {
  // UTC day math: `inDays` is exact, no DST hour drift.
  final today = DateTime.utc(now.year, now.month, now.day);
  final buckets = <DateGroupKind, List<DrillingActivityModel>>{};
  final months = <DateTime, List<DrillingActivityModel>>{};
  for (final item in items) {
    final date = item.activityDate ?? item.updatedAt;
    final day = DateTime.utc(date.year, date.month, date.day);
    final ago = today.difference(day).inDays;
    final DateGroupKind? kind = switch (ago) {
      <= 0 => DateGroupKind.today,
      1 => DateGroupKind.yesterday,
      <= 7 => DateGroupKind.last7,
      <= 30 => DateGroupKind.last30,
      _ => null,
    };
    if (kind != null) {
      buckets.putIfAbsent(kind, () => []).add(item);
    } else {
      months.putIfAbsent(DateTime.utc(day.year, day.month), () => []).add(item);
    }
  }

  final monthKeys = months.keys.toList()..sort((a, b) => b.compareTo(a));
  final result = [
    for (final kind in DateGroupKind.values)
      if (kind != DateGroupKind.month && buckets[kind] != null)
        DateGroup(kind, buckets[kind]!),
    for (final month in monthKeys)
      DateGroup(DateGroupKind.month, months[month]!, month: month),
  ];
  return newestFirst ? result : result.reversed.toList();
}
