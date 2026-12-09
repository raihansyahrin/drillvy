import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/save_status_label_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Bottom of the form: saved time, missing-fields line, then Save draft and Submit.
class FormBottomActions extends StatelessWidget {
  const FormBottomActions({
    required this.submitKey,
    required this.wide,
    required this.onGoToMissing,
    required this.onSubmit,
    required this.onSaveDraft,
    super.key,
  });

  /// Measured by the scroll controller to keep the scroll-down arrow off it.
  final GlobalKey submitKey;

  /// Wide layout puts Save draft and Submit side by side.
  final bool wide;
  final VoidCallback onGoToMissing;
  final VoidCallback onSubmit;
  final VoidCallback onSaveDraft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocSelector<
      ActivityFormCubit,
      ActivityFormState,
      ({bool readOnly, bool isSaving, int remaining, String missing})
    >(
      selector: (state) => (
        readOnly: state.readOnly,
        isSaving: state.isSaving,
        remaining: state.missingFields.length,
        missing: missingFieldNames(l10n, state.missingFields),
      ),
      builder: (context, actions) {
        if (actions.readOnly) return const SizedBox.shrink();
        return Padding(
          key: submitKey,
          padding: const EdgeInsets.only(top: AppTokens.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Saved time on its own line, the missing summary right above Save.
              const _SavedTimeLabel(),
              if (actions.missing.isNotEmpty)
                _MissingLine(text: actions.missing, onTap: onGoToMissing),
              const SizedBox(height: AppTokens.space8),
              FormActionsWidget(
                isSaving: actions.isSaving,
                remainingCount: actions.remaining,
                onSubmit: onSubmit,
                onSaveDraft: onSaveDraft,
                sideBySide: wide,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SavedTimeLabel extends StatelessWidget {
  const _SavedTimeLabel();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      widthFactor: 1,
      child: BlocSelector<ActivityFormCubit, ActivityFormState, DateTime?>(
        selector: (state) => state.lastSavedAt,
        builder: (context, lastSavedAt) =>
            SaveStatusLabelWidget(lastSavedAt: lastSavedAt),
      ),
    );
  }
}

/// Tappable summary of the unfilled cards. Tap jumps to the first one.
class _MissingLine extends StatelessWidget {
  const _MissingLine({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: l10n.goToMissingField,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: AppTokens.space8),
          child: Text(
            l10n.progressMissing(text),
            key: const ValueKey('progress-missing-line'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Localized names of the unfilled cards, comma separated; empty when all are filled.
String missingFieldNames(AppLocalizations l10n, Set<ActivityField> missing) {
  return [
    for (final field in ActivityField.values)
      if (missing.contains(field)) _fieldName(l10n, field),
  ].join(', ');
}

String _fieldName(AppLocalizations l10n, ActivityField field) =>
    switch (field) {
      ActivityField.activityDate => l10n.fieldDate,
      ActivityField.holeId => l10n.fieldHoleId,
      ActivityField.accelerometer => l10n.accelerometer,
      ActivityField.gyroscope => l10n.gyroscope,
      ActivityField.photo => l10n.photoLabel,
      ActivityField.workStatus => l10n.fieldStatus,
    };
