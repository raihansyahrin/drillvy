import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class HoleIdFieldWidget extends StatelessWidget {
  const HoleIdFieldWidget({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.readOnly,
    required this.onChanged,
    this.errorText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool readOnly;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      readOnly: readOnly,
      maxLength: AppLimits.maxHoleIdLength,
      style: TextStyle(fontSize: 16, color: tokens.textPrimary),
      decoration: InputDecoration(
        labelText: l10n.fieldHoleId,
        errorText: errorText,
      ),
      onChanged: onChanged,
    );
  }
}
