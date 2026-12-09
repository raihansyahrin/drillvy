import 'dart:async';

import 'package:flutter/material.dart';

import 'package:drillvy/core/utils/app_date_format.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../cubit/activity_list_state.dart';
import 'app_date_picker_sheet.dart';

/// Opens the filter sheet and returns the chosen filter, or null on dismiss.
Future<ActivityListFilter?> showActivityFilterSheet(
  BuildContext context,
  ActivityListFilter current,
) {
  return showAppSheet<ActivityListFilter>(
    context: context,
    builder: (_) => _ActivityFilterSheet(initial: current),
  );
}

class _ActivityFilterSheet extends StatefulWidget {
  const _ActivityFilterSheet({required this.initial});

  final ActivityListFilter initial;

  @override
  State<_ActivityFilterSheet> createState() => _ActivityFilterSheetState();
}

class _ActivityFilterSheetState extends State<_ActivityFilterSheet> {
  late StatusFilter _status = widget.initial.status;
  late DateFilter _date = widget.initial.date;
  late DateTime? _picked = widget.initial.pickedDate;
  late ListSort _sort = widget.initial.sort;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await AppDatePickerSheet.show(
      context,
      initialDate: _picked ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateFilter.picked;
      _picked = picked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final pickedLabel = _picked == null
        ? l10n.filterPickDate
        : AppDateFormat.date(_picked!, l10n.localeName);

    return AppBottomSheet(
      title: l10n.filterTitle,
      footer: Row(
        children: [
          Expanded(
            child: AppButton(
              label: l10n.filterReset,
              variant: AppButtonVariant.outline,
              fullWidth: true,
              onPressed: () => setState(() {
                _status = StatusFilter.all;
                _date = DateFilter.all;
                _picked = null;
                _sort = ListSort.newest;
              }),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: AppButton(
              label: l10n.filterApply,
              fullWidth: true,
              onPressed: () => Navigator.of(context).pop(
                ActivityListFilter(
                  status: _status,
                  date: _date,
                  pickedDate: _date == DateFilter.picked ? _picked : null,
                  sort: _sort,
                ),
              ),
            ),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionLabel(text: l10n.filterStatusSection, tokens: tokens),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              _FilterChip(
                label: l10n.filterAll,
                selected: _status == StatusFilter.all,
                onTap: () => setState(() => _status = StatusFilter.all),
              ),
              _FilterChip(
                label: l10n.statusComplete,
                selected: _status == StatusFilter.complete,
                onTap: () => setState(() => _status = StatusFilter.complete),
              ),
              _FilterChip(
                label: l10n.statusNotComplete,
                selected: _status == StatusFilter.notComplete,
                onTap: () => setState(() => _status = StatusFilter.notComplete),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          _SectionLabel(text: l10n.filterDateSection, tokens: tokens),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              _FilterChip(
                label: l10n.filterAll,
                selected: _date == DateFilter.all,
                onTap: () => setState(() => _date = DateFilter.all),
              ),
              _FilterChip(
                label: l10n.filterToday,
                selected: _date == DateFilter.today,
                onTap: () => setState(() => _date = DateFilter.today),
              ),
              _FilterChip(
                label: l10n.filterLast7,
                selected: _date == DateFilter.last7,
                onTap: () => setState(() => _date = DateFilter.last7),
              ),
              _FilterChip(
                label: l10n.filterLast30,
                selected: _date == DateFilter.last30,
                onTap: () => setState(() => _date = DateFilter.last30),
              ),
              _FilterChip(
                label: pickedLabel,
                selected: _date == DateFilter.picked,
                onTap: () => unawaited(_pickDate()),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          _SectionLabel(text: l10n.filterSortSection, tokens: tokens),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              _FilterChip(
                label: l10n.sortNewest,
                selected: _sort == ListSort.newest,
                onTap: () => setState(() => _sort = ListSort.newest),
              ),
              _FilterChip(
                label: l10n.sortOldest,
                selected: _sort == ListSort.oldest,
                onTap: () => setState(() => _sort = ListSort.oldest),
              ),
              _FilterChip(
                label: l10n.sortHoleIdAsc,
                selected: _sort == ListSort.holeIdAsc,
                onTap: () => setState(() => _sort = ListSort.holeIdAsc),
              ),
              _FilterChip(
                label: l10n.sortCompleteFirst,
                selected: _sort == ListSort.completeFirst,
                onTap: () => setState(() => _sort = ListSort.completeFirst),
              ),
              _FilterChip(
                label: l10n.sortNotCompleteFirst,
                selected: _sort == ListSort.notCompleteFirst,
                onTap: () => setState(() => _sort = ListSort.notCompleteFirst),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, required this.tokens});

  final String text;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: tokens.textSecondary,
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.fieldFill,
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              border: Border.all(
                color: selected ? tokens.primary : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
