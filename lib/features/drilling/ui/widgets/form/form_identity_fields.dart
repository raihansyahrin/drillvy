import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_notice_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Activity date card. Rebuilds only when its own value, error or mode changes.
class FormDateField extends StatelessWidget {
  const FormDateField({required this.fieldKey, super.key});

  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ActivityFormCubit, ActivityFormState>(
      buildWhen: (prev, curr) =>
          prev.draft.activityDate != curr.draft.activityDate ||
          prev.readOnly != curr.readOnly ||
          prev.invalid.contains(ActivityField.activityDate) !=
              curr.invalid.contains(ActivityField.activityDate),
      builder: (context, state) => DateFieldWidget(
        key: fieldKey,
        date: state.draft.activityDate,
        readOnly: state.readOnly,
        errorText: state.invalid.contains(ActivityField.activityDate)
            ? l10n.required
            : null,
        onChanged: context.read<ActivityFormCubit>().setDate,
      ),
    );
  }
}

/// Hole id text card with the suggested id and the error text.
class FormHoleIdField extends StatelessWidget {
  const FormHoleIdField({
    required this.fieldKey,
    required this.controller,
    required this.focusNode,
    super.key,
  });

  final Key? fieldKey;
  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ActivityFormCubit, ActivityFormState>(
      buildWhen: (prev, curr) =>
          prev.readOnly != curr.readOnly ||
          prev.suggestedHoleId != curr.suggestedHoleId ||
          prev.invalid.contains(ActivityField.holeId) !=
              curr.invalid.contains(ActivityField.holeId),
      builder: (context, state) => HoleIdFieldWidget(
        key: fieldKey,
        controller: controller,
        focusNode: focusNode,
        suggestedHoleId: state.suggestedHoleId,
        readOnly: state.readOnly,
        errorText: state.invalid.contains(ActivityField.holeId)
            ? l10n.required
            : null,
        onChanged: context.read<ActivityFormCubit>().setHoleId,
      ),
    );
  }
}

/// Shows the existing record that has the same hole id and date, if any.
class FormDuplicateNotice extends StatelessWidget {
  const FormDuplicateNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      ActivityFormCubit,
      ActivityFormState,
      DrillingActivityModel?
    >(
      selector: (state) => state.duplicateNotice,
      builder: (context, duplicateNotice) {
        if (duplicateNotice == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: DuplicateNoticeWidget(
            duplicate: duplicateNotice,
            onOpenExisting: () => context.go('/activity/${duplicateNotice.id}'),
          ),
        );
      },
    );
  }
}
