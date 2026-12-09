import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'app_date_picker_sheet.dart';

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

  static final Map<String, DateFormat> _dateFormats = {};

  static String _formatDate(DateTime date, String localeName) {
    final formatter = _dateFormats.putIfAbsent(
      localeName,
      () => DateFormat.yMMMMd(localeName),
    );
    return formatter.format(date);
  }

  Future<void> _pickDate(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = date != null && !date!.isAfter(now) ? date! : now;
    final picked = await AppDatePickerSheet.show(
      context,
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
    final tokens = context.tokens;
    final formatted = date == null
        ? ''
        : _formatDate(date!, l10n.localeName);

    return AppCard(
      borderRadius: 28,
      showShadow: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionLabel(l10n.fieldDate),
          const SizedBox(height: AppTokens.space12),
          Semantics(
            label: l10n.fieldDate,
            button: !readOnly,
            child: Material(
              color: tokens.fieldFill,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: readOnly ? null : () => _pickDate(context),
                borderRadius: BorderRadius.circular(18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 58),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space20,
                      vertical: AppTokens.space12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatted.isEmpty ? l10n.dateHint : formatted,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              color: formatted.isEmpty
                                  ? tokens.textSecondary
                                  : tokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTokens.space8),
                        AppIcon(
                          AppIcons.calendar,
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
          if (errorText != null) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              errorText!,
              style: TextStyle(fontSize: 14, color: tokens.danger),
            ),
          ],
        ],
      ),
    );
  }
}
