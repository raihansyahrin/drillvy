import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class WorkStatusDropdownWidget extends StatefulWidget {
  const WorkStatusDropdownWidget({
    super.key,
    required this.value,
    required this.readOnly,
    required this.onChanged,
    this.errorText,
  });

  final WorkStatus? value;
  final bool readOnly;
  final ValueChanged<WorkStatus> onChanged;
  final String? errorText;

  @override
  State<WorkStatusDropdownWidget> createState() =>
      _WorkStatusDropdownWidgetState();
}

class _WorkStatusDropdownWidgetState extends State<WorkStatusDropdownWidget> {
  bool _sheetOpen = false;

  Future<void> _openSheet() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sheetOpen = true);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final selected = await showAppSheet<WorkStatus>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        title: l10n.fieldStatus,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusOptionRow(
              label: l10n.statusComplete,
              dotColor: tokens.submittedAccent,
              selected: widget.value == WorkStatus.complete,
              onTap: () => Navigator.of(sheetContext).pop(WorkStatus.complete),
            ),
            const SizedBox(height: AppTokens.space8),
            _StatusOptionRow(
              label: l10n.statusNotComplete,
              dotColor: tokens.draftAccent,
              selected: widget.value == WorkStatus.notComplete,
              onTap: () =>
                  Navigator.of(sheetContext).pop(WorkStatus.notComplete),
            ),
          ],
        ),
      ),
    );
    if (mounted) {
      setState(() => _sheetOpen = false);
      if (selected != null) {
        widget.onChanged(selected);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final value = widget.value;

    final String displayLabel;
    final Color textColor;
    final Color? dotFill;
    final Color? dotRing;

    switch (value) {
      case WorkStatus.complete:
        displayLabel = l10n.statusComplete;
        textColor = tokens.textPrimary;
        dotFill = tokens.submittedAccent;
        dotRing = null;
      case WorkStatus.notComplete:
        displayLabel = l10n.statusNotComplete;
        textColor = tokens.textPrimary;
        dotFill = tokens.draftAccent;
        dotRing = null;
      case null:
        displayLabel = l10n.statusHint;
        textColor = tokens.textSecondary;
        dotFill = null;
        dotRing = tokens.textSecondary;
    }

    return AppCard(
      borderRadius: 28,
      showShadow: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionLabel(l10n.fieldStatus),
          const SizedBox(height: AppTokens.space12),
          Semantics(
            label: l10n.fieldStatus,
            value: displayLabel,
            button: !widget.readOnly,
            expanded: _sheetOpen,
            child: Material(
              color: tokens.fieldFill,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: widget.readOnly ? null : _openSheet,
                borderRadius: BorderRadius.circular(18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: widget.errorText != null
                        ? Border.all(color: tokens.danger, width: 1.5)
                        : null,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 58),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space20,
                        vertical: AppTokens.space12,
                      ),
                      child: Row(
                        children: [
                          _StatusDot(fill: dotFill, ring: dotRing),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: Text(
                              displayLabel,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.space8),
                          AppIcon(
                            AppIcons.navArrowDown,
                            size: AppTokens.icon20,
                            color: tokens.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.errorText != null) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              widget.errorText!,
              style: TextStyle(fontSize: 14, color: tokens.danger),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({this.fill, this.ring});

  final Color? fill;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 10,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: ring != null ? Border.all(color: ring!, width: 1.5) : null,
        ),
      ),
    );
  }
}

class _StatusOptionRow extends StatelessWidget {
  const _StatusOptionRow({
    required this.label,
    required this.dotColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color dotColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: selected ? tokens.fieldFill : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: AppTokens.space12,
            ),
            child: Row(
              children: [
                _StatusDot(fill: dotColor),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                if (selected)
                  AppIcon(
                    AppIcons.check,
                    size: AppTokens.icon20,
                    color: tokens.primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
