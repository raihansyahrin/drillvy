import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';

enum _DatePickerView { day, month, year }

class AppDatePickerSheet extends StatefulWidget {
  const AppDatePickerSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    super.key,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    return showAppSheet<DateTime>(
      context: context,
      builder: (sheetContext) => AppDatePickerSheet(
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
      ),
    );
  }

  @override
  State<AppDatePickerSheet> createState() => _AppDatePickerSheetState();
}

class _AppDatePickerSheetState extends State<AppDatePickerSheet> {
  static final Map<String, DateFormat> _monthYearFormats = {};
  static final Map<String, DateFormat> _shortMonthFormats = {};
  static final Map<String, DateFormat> _fullDateFormats = {};

  late DateTime _selectedDate;
  late DateTime _displayedMonth;
  late DateTime _firstDate;
  late DateTime _lastDate;
  _DatePickerView _view = _DatePickerView.day;

  @override
  void initState() {
    super.initState();
    _firstDate = DateUtils.dateOnly(widget.firstDate);
    _lastDate = DateUtils.dateOnly(widget.lastDate);
    _selectedDate = _clampDate(DateUtils.dateOnly(widget.initialDate));
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  DateTime _clampDate(DateTime date) {
    if (date.isBefore(_firstDate)) return _firstDate;
    if (date.isAfter(_lastDate)) return _lastDate;
    return date;
  }

  static String _formatMonthYear(DateTime month, String locale) {
    final fmt = _monthYearFormats.putIfAbsent(
      locale,
      () => DateFormat.yMMMM(locale),
    );
    return fmt.format(month);
  }

  static String _formatShortMonth(int month, String locale) {
    final fmt = _shortMonthFormats.putIfAbsent(
      locale,
      () => DateFormat.MMM(locale),
    );
    return fmt.format(DateTime(2026, month));
  }

  static String _formatFullDate(DateTime date, String locale) {
    final fmt = _fullDateFormats.putIfAbsent(
      locale,
      () => DateFormat.yMMMMd(locale),
    );
    return fmt.format(date);
  }

  bool _isMonthAllowed(int year, int month) {
    final monthStart = DateTime(year, month);
    final monthEnd = DateTime(year, month + 1, 0);
    return !monthEnd.isBefore(_firstDate) && !monthStart.isAfter(_lastDate);
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + delta);
    if (_isMonthAllowed(next.year, next.month)) {
      setState(() => _displayedMonth = next);
    }
  }

  void _shiftYear(int delta) {
    final targetYear = _displayedMonth.year + delta;
    if (targetYear < _firstDate.year || targetYear > _lastDate.year) return;
    setState(() {
      _displayedMonth = DateTime(targetYear, _displayedMonth.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final today = DateUtils.dateOnly(DateTime.now());

    return AppBottomSheet(
      title: l10n.pickDateTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(l10n, tokens),
          const SizedBox(height: AppTokens.space8),
          switch (_view) {
            _DatePickerView.day => _buildDayGrid(context, l10n, tokens, today),
            _DatePickerView.month => _buildMonthGrid(l10n, tokens),
            _DatePickerView.year => _buildYearGrid(tokens),
          },
          const SizedBox(height: AppTokens.space16),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              AppButton(
                label: l10n.cancelAction,
                variant: AppButtonVariant.text,
                onPressed: () => Navigator.of(context).pop(),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 112),
                child: AppButton(
                  label: l10n.selectAction,
                  variant: AppButtonVariant.primary,
                  onPressed: () => Navigator.of(context).pop(_selectedDate),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, AppTokens tokens) {
    final canPrev = _view == _DatePickerView.day
        ? _isMonthAllowed(_displayedMonth.year, _displayedMonth.month - 1)
        : _view == _DatePickerView.month &&
              _displayedMonth.year > _firstDate.year;
    final canNext = _view == _DatePickerView.day
        ? _isMonthAllowed(_displayedMonth.year, _displayedMonth.month + 1)
        : _view == _DatePickerView.month &&
              _displayedMonth.year < _lastDate.year;

    final headerLabel = switch (_view) {
      _DatePickerView.day => _formatMonthYear(_displayedMonth, l10n.localeName),
      _DatePickerView.month => '${_displayedMonth.year}',
      _DatePickerView.year => '${_firstDate.year} – ${_lastDate.year}',
    };

    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTokens.radius12),
              onTap: () => setState(() {
                _view = switch (_view) {
                  _DatePickerView.day => _DatePickerView.month,
                  _DatePickerView.month => _DatePickerView.year,
                  _DatePickerView.year => _DatePickerView.day,
                };
              }),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space4,
                    vertical: AppTokens.space8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          headerLabel,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.space4),
                      AppIcon(
                        AppIcons.navArrowDown,
                        size: AppTokens.icon16,
                        color: tokens.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_view != _DatePickerView.year) ...[
          IconButton(
            tooltip: l10n.previousMonth,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: canPrev
                ? () => _view == _DatePickerView.day
                      ? _shiftMonth(-1)
                      : _shiftYear(-1)
                : null,
            icon: AppIcon(
              AppIcons.navArrowLeft,
              size: AppTokens.icon20,
              color: canPrev
                  ? tokens.textPrimary
                  : tokens.textSecondary.withValues(alpha: 0.35),
            ),
          ),
          IconButton(
            tooltip: l10n.nextMonth,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: canNext
                ? () => _view == _DatePickerView.day
                      ? _shiftMonth(1)
                      : _shiftYear(1)
                : null,
            icon: AppIcon(
              AppIcons.navArrowRight,
              size: AppTokens.icon20,
              color: canNext
                  ? tokens.textPrimary
                  : tokens.textSecondary.withValues(alpha: 0.35),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDayGrid(
    BuildContext context,
    AppLocalizations l10n,
    AppTokens tokens,
    DateTime today,
  ) {
    final materialL10n = MaterialLocalizations.of(context);
    final firstDayOffset = l10n.localeName.startsWith('id')
        ? 1
        : materialL10n.firstDayOfWeekIndex;
    final weekdays = materialL10n.narrowWeekdays;
    final firstOfMonth = DateTime(_displayedMonth.year, _displayedMonth.month);
    final daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final monthFirstIdx = firstOfMonth.weekday % 7;
    final leadingBlanks = (monthFirstIdx - firstDayOffset + 7) % 7;
    final totalCells = leadingBlanks + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppTokens.space4,
                  ),
                  child: Center(
                    child: Text(
                      weekdays[(firstDayOffset + i) % 7],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var row = 0; row < rowCount; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: _buildDayCell(
                    context: context,
                    dayIndex: row * 7 + col - leadingBlanks + 1,
                    daysInMonth: daysInMonth,
                    l10n: l10n,
                    tokens: tokens,
                    today: today,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildDayCell({
    required BuildContext context,
    required int dayIndex,
    required int daysInMonth,
    required AppLocalizations l10n,
    required AppTokens tokens,
    required DateTime today,
  }) {
    if (dayIndex < 1 || dayIndex > daysInMonth) {
      return const SizedBox(height: 48);
    }

    final date = DateTime(
      _displayedMonth.year,
      _displayedMonth.month,
      dayIndex,
    );
    final isDisabled = date.isBefore(_firstDate) || date.isAfter(_lastDate);
    final isSelected = DateUtils.isSameDay(date, _selectedDate);
    final isToday = DateUtils.isSameDay(date, today);
    final fullDate = _formatFullDate(date, l10n.localeName);
    final semanticsLabel = isSelected
        ? l10n.datePickerDaySelected(fullDate)
        : fullDate;

    final BoxDecoration? decoration;
    if (isSelected) {
      decoration = BoxDecoration(color: tokens.primary, shape: BoxShape.circle);
    } else if (isToday) {
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: tokens.primary, width: 1.5),
      );
    } else {
      decoration = null;
    }

    final textColor = isSelected
        ? tokens.onPrimary
        : isDisabled
        ? tokens.textSecondary.withValues(alpha: 0.35)
        : tokens.textPrimary;

    final scaledFontSize = MediaQuery.textScalerOf(context).scale(15);
    final lineHeight = scaledFontSize > 48 ? 1.2 : 48 / scaledFontSize;

    return Semantics(
      label: semanticsLabel,
      button: !isDisabled,
      selected: isSelected,
      enabled: !isDisabled,
      excludeSemantics: true,
      child: InkResponse(
        onTap: isDisabled ? null : () => setState(() => _selectedDate = date),
        radius: AppTokens.radius24,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (decoration != null)
                DecoratedBox(
                  decoration: decoration,
                  child: const SizedBox.square(dimension: 38),
                ),
              SizedBox(
                width: double.infinity,
                child: Text(
                  '$dayIndex',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 15,
                    height: lineHeight,
                    fontWeight: isSelected || isToday
                        ? FontWeight.bold
                        : FontWeight.w500,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthGrid(AppLocalizations l10n, AppTokens tokens) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < 4; row++)
          Row(
            children: [
              for (var col = 0; col < 3; col++)
                Expanded(
                  child: _buildMonthCell(
                    month: row * 3 + col + 1,
                    l10n: l10n,
                    tokens: tokens,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildMonthCell({
    required int month,
    required AppLocalizations l10n,
    required AppTokens tokens,
  }) {
    final enabled = _isMonthAllowed(_displayedMonth.year, month);
    final isCurrent =
        _displayedMonth.year == _selectedDate.year &&
        month == _selectedDate.month;
    final label = _formatShortMonth(month, l10n.localeName);

    return Padding(
      padding: const EdgeInsets.all(AppTokens.space4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        onTap: enabled
            ? () => setState(() {
                _displayedMonth = DateTime(_displayedMonth.year, month);
                _view = _DatePickerView.day;
              })
            : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isCurrent ? tokens.primary : tokens.fieldFill,
              borderRadius: BorderRadius.circular(AppTokens.radius12),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space8,
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isCurrent
                          ? tokens.onPrimary
                          : enabled
                          ? tokens.textPrimary
                          : tokens.textSecondary.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildYearGrid(AppTokens tokens) {
    final years = [for (var y = _lastDate.year; y >= _firstDate.year; y--) y];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 240),
      child: GridView.builder(
        shrinkWrap: true,
        itemCount: years.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisExtent: 52,
          crossAxisSpacing: AppTokens.space8,
          mainAxisSpacing: AppTokens.space8,
        ),
        itemBuilder: (context, index) {
          final year = years[index];
          final isCurrent = year == _displayedMonth.year;
          return InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radius12),
            onTap: () => setState(() {
              var nextMonth = _displayedMonth.month;
              if (year == _firstDate.year && nextMonth < _firstDate.month) {
                nextMonth = _firstDate.month;
              } else if (year == _lastDate.year &&
                  nextMonth > _lastDate.month) {
                nextMonth = _lastDate.month;
              }
              _displayedMonth = DateTime(year, nextMonth);
              _view = _DatePickerView.month;
            }),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isCurrent ? tokens.primary : tokens.fieldFill,
                borderRadius: BorderRadius.circular(AppTokens.radius12),
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$year',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isCurrent ? tokens.onPrimary : tokens.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
