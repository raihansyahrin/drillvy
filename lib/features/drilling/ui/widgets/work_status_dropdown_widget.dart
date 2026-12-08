import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class WorkStatusDropdownWidget extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: DropdownButtonFormField<WorkStatus>(
        initialValue: value,
        isExpanded: true,
        style: TextStyle(fontSize: 16, color: tokens.textPrimary),
        decoration: InputDecoration(
          labelText: l10n.fieldStatus,
          errorText: errorText,
        ),
        items: [
          DropdownMenuItem(
            value: WorkStatus.complete,
            child: Text(l10n.statusComplete),
          ),
          DropdownMenuItem(
            value: WorkStatus.notComplete,
            child: Text(l10n.statusNotComplete),
          ),
        ],
        onChanged: readOnly
            ? null
            : (selected) {
                if (selected != null) onChanged(selected);
              },
      ),
    );
  }
}
