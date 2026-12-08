import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateFieldWidget extends StatelessWidget {
  const DateFieldWidget({
    super.key,
    required this.date,
    required this.readOnly,
    required this.onChanged,
    this.errorText,
  });

  final DateTime? date;
  final bool readOnly;
  final ValueChanged<DateTime> onChanged;
  final String? errorText;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = date != null && !date!.isAfter(now) ? date! : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final formatted = date == null
        ? ''
        : DateFormat.yMMMd(l10n.localeName).format(date!);

    return Semantics(
      label: l10n.fieldDate,
      button: !readOnly,
      child: InkWell(
        onTap: readOnly ? null : () => _pickDate(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.fieldDate,
              errorText: errorText,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: Text(
              formatted,
              style: TextStyle(fontSize: 16, color: tokens.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
