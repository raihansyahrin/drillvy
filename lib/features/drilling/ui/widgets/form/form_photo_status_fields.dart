import 'dart:async';

import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Photo card. Taps are handed to the page, which asks for permission first.
class FormPhotoField extends StatelessWidget {
  const FormPhotoField({
    required this.fieldKey,
    required this.onPickPhoto,
    super.key,
  });

  final Key? fieldKey;

  /// Called with the chosen source and the current draft id.
  final void Function(ImageSource source, int? draftId) onPickPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ActivityFormCubit, ActivityFormState>(
      buildWhen: (prev, curr) =>
          prev.draft.photoPath != curr.draft.photoPath ||
          prev.pickingPhoto != curr.pickingPhoto ||
          prev.readOnly != curr.readOnly ||
          prev.invalid.contains(ActivityField.photo) !=
              curr.invalid.contains(ActivityField.photo),
      builder: (context, state) => PhotoPickerWidget(
        key: fieldKey,
        photoPath: state.draft.photoPath,
        pickingPhoto: state.pickingPhoto,
        readOnly: state.readOnly,
        errorText: state.invalid.contains(ActivityField.photo)
            ? l10n.required
            : null,
        onPickSource: (source) => onPickPhoto(source, state.draft.id),
        onRemove: () =>
            unawaited(context.read<ActivityFormCubit>().removePhoto()),
      ),
    );
  }
}

/// Work status dropdown card.
class FormStatusField extends StatelessWidget {
  const FormStatusField({required this.fieldKey, super.key});

  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ActivityFormCubit, ActivityFormState>(
      buildWhen: (prev, curr) =>
          prev.draft.workStatus != curr.draft.workStatus ||
          prev.readOnly != curr.readOnly ||
          prev.invalid.contains(ActivityField.workStatus) !=
              curr.invalid.contains(ActivityField.workStatus),
      builder: (context, state) => WorkStatusDropdownWidget(
        key: fieldKey,
        value: state.draft.workStatus,
        readOnly: state.readOnly,
        errorText: state.invalid.contains(ActivityField.workStatus)
            ? l10n.required
            : null,
        onChanged: context.read<ActivityFormCubit>().setWorkStatus,
      ),
    );
  }
}
