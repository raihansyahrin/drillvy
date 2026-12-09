import 'package:drillvy/injection_container.dart';
import 'dart:async';

import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// One capture card for a sensor (accelerometer or gyroscope).
class FormSensorField extends StatelessWidget {
  const FormSensorField({
    required this.fieldKey,
    required this.field,
    required this.sensor,
    required this.title,
    required this.unit,
    required this.scale,
    super.key,
  });

  final Key? fieldKey;
  final ActivityField field;
  final SensorType sensor;
  final String title;
  final String unit;
  final double scale;

  SensorReadingModel? _readingOf(ActivityDraftModel draft) =>
      sensor == SensorType.accelerometer
      ? draft.accelerometer
      : draft.gyroscope;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sensors = sl<SensorService>();
    return BlocBuilder<ActivityFormCubit, ActivityFormState>(
      buildWhen: (prev, curr) =>
          _readingOf(prev.draft) != _readingOf(curr.draft) ||
          prev.capturing.contains(sensor) != curr.capturing.contains(sensor) ||
          prev.readOnly != curr.readOnly ||
          prev.invalid.contains(field) != curr.invalid.contains(field),
      builder: (context, state) {
        final reading = _readingOf(state.draft);
        return SensorCaptureWidget(
          key: fieldKey,
          title: title,
          unit: unit,
          scale: scale,
          reading: reading,
          isCapturing: state.capturing.contains(sensor),
          isUnsteady: reading != null && sensors.isUnsteady(sensor, reading),
          readOnly: state.readOnly,
          errorText: state.invalid.contains(field) ? l10n.required : null,
          onCapture: () =>
              unawaited(context.read<ActivityFormCubit>().capture(sensor)),
        );
      },
    );
  }
}
