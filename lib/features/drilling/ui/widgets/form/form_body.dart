import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:drillvy/features/drilling/ui/pages/form_scroll_controller.dart';
import 'package:drillvy/features/drilling/ui/widgets/constrained_body_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_bottom_actions.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_identity_fields.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_photo_status_fields.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_scroll_chrome.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_sensor_field.dart';
import 'package:drillvy/features/drilling/ui/widgets/read_only_detail_body.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Loaded form: the scrollable column of field cards, plus the bottom fade
/// and scroll-down arrow. Shows the read-only detail when the cubit is in that mode.
class FormBody extends StatelessWidget {
  const FormBody({
    required this.scroll,
    required this.keyboardOpen,
    required this.fieldKeys,
    required this.holeIdController,
    required this.holeIdFocus,
    required this.onPickPhoto,
    required this.onGoToMissing,
    required this.onSubmit,
    required this.onSaveDraft,
    super.key,
  });

  final FormScrollController scroll;

  /// Read above the Scaffold: its body hides the keyboard inset.
  final bool keyboardOpen;
  final Map<ActivityField, GlobalKey> fieldKeys;
  final TextEditingController holeIdController;
  final FocusNode holeIdFocus;
  final void Function(ImageSource source, int? draftId) onPickPhoto;
  final VoidCallback onGoToMissing;
  final VoidCallback onSubmit;
  final VoidCallback onSaveDraft;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: NotificationListener<ScrollMetricsNotification>(
                  onNotification: (_) {
                    scroll.scheduleBottomFadeUpdate();
                    return false;
                  },
                  child: Scrollbar(
                    controller: scroll.scrollController,
                    thumbVisibility: true,
                    thickness: 4,
                    // Radius 2-3 dp: tiny bar/indicator corner, no token.
                    radius: const Radius.circular(2),
                    child: SingleChildScrollView(
                      controller: scroll.scrollController,
                      padding: EdgeInsets.fromLTRB(
                        AppTokens.space20,
                        AppTokens.space8,
                        AppTokens.space20,
                        AppTokens.space24 +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) =>
                            _content(constraints.maxWidth >= kWideFormWidth),
                      ),
                    ),
                  ),
                ),
              ),
              if (!keyboardOpen) ...[
                FormBottomFade(scroll: scroll),
                FormScrollDownArrow(scroll: scroll),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _content(bool wide) {
    return ConstrainedBodyWidget(
      wide: wide,
      child: BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
        selector: (state) => state.readOnly,
        builder: (context, readOnly) {
          if (readOnly) return _readOnlyDetail(wide);
          return _editFields(AppLocalizations.of(context), wide);
        },
      ),
    );
  }

  Widget _readOnlyDetail(bool wide) {
    // Detail uses a 24 dp side gutter: the scroll view gives 20 dp, plus 4 here.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space4),
      child:
          BlocSelector<
            ActivityFormCubit,
            ActivityFormState,
            ({ActivityDraftModel draft, DateTime? submittedAt})
          >(
            selector: (state) =>
                (draft: state.draft, submittedAt: state.submittedAt),
            builder: (context, detail) => ReadOnlyDetailBody(
              draft: detail.draft,
              submittedAt: detail.submittedAt,
              wide: wide,
            ),
          ),
    );
  }

  /// Edit mode cards. Wide layout puts the left and right columns side by side.
  Widget _editFields(AppLocalizations l10n, bool wide) {
    final dateField = FormDateField(
      fieldKey: fieldKeys[ActivityField.activityDate],
    );
    final holeField = FormHoleIdField(
      fieldKey: fieldKeys[ActivityField.holeId],
      controller: holeIdController,
      focusNode: holeIdFocus,
    );
    final accelField = _accelerometerField(l10n);
    final gyroField = _gyroscopeField(l10n);
    final photoField = FormPhotoField(
      fieldKey: fieldKeys[ActivityField.photo],
      onPickPhoto: onPickPhoto,
    );
    final statusField = FormStatusField(
      fieldKey: fieldKeys[ActivityField.workStatus],
    );
    final bottom = FormBottomActions(
      submitKey: scroll.submitKey,
      wide: wide,
      onGoToMissing: onGoToMissing,
      onSubmit: onSubmit,
      onSaveDraft: onSaveDraft,
    );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          dateField,
          const SizedBox(height: 12),
          holeField,
          const FormDuplicateNotice(),
          const SizedBox(height: 12),
          accelField,
          const SizedBox(height: 12),
          gyroField,
          const SizedBox(height: 12),
          photoField,
          const SizedBox(height: 12),
          statusField,
          bottom,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormColumns(
          left: [
            dateField,
            const SizedBox(height: 12),
            holeField,
            const FormDuplicateNotice(),
            const SizedBox(height: 12),
            statusField,
            const SizedBox(height: 12),
            photoField,
          ],
          right: [accelField, const SizedBox(height: 12), gyroField],
        ),
        bottom,
      ],
    );
  }

  FormSensorField _accelerometerField(AppLocalizations l10n) => FormSensorField(
    fieldKey: fieldKeys[ActivityField.accelerometer],
    field: ActivityField.accelerometer,
    sensor: SensorType.accelerometer,
    title: l10n.accelerometer,
    unit: 'm/s²',
    scale: 10.0,
  );

  FormSensorField _gyroscopeField(AppLocalizations l10n) => FormSensorField(
    fieldKey: fieldKeys[ActivityField.gyroscope],
    field: ActivityField.gyroscope,
    sensor: SensorType.gyroscope,
    title: l10n.gyroscope,
    unit: 'rad/s',
    scale: 5.0,
  );
}
