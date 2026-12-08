import 'dart:async';

import 'package:drillvy/core/layout/window_size_helper.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:drillvy/features/drilling/ui/pages/camera_permission_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/constrained_body_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_notice_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/save_status_label_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({super.key, this.id, this.recoveredPhotoPath});

  final int? id;
  final String? recoveredPhotoPath;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  late final ActivityFormCubit _cubit;
  late final bool _ownsCubit;
  ActivityWorkspaceCubit? _workspaceCubit;
  late final TextEditingController _holeIdController;
  late final FocusNode _holeIdFocus;
  late final ScrollController _scrollController;
  late final AppLifecycleListener _lifecycleListener;
  final Map<ActivityField, GlobalKey> _fieldKeys = {
    for (final field in ActivityField.values) field: GlobalKey(),
  };
  late ActivityFormState _previousState;
  bool _pendingSubmit = false;
  bool _showingDuplicateDialog = false;

  T? _maybeRead<T>(BuildContext context) {
    try {
      return context.read<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _workspaceCubit = _maybeRead<ActivityWorkspaceCubit>(context);
    final provided = _maybeRead<ActivityFormCubit>(context);
    if (provided != null) {
      _cubit = provided;
      _ownsCubit = false;
    } else {
      _cubit = ActivityFormCubit(
        context.read<DrillingRepository>(),
        context.read<SensorService>(),
        context.read<ImageService>(),
      );
      _ownsCubit = true;
    }
    _previousState = _cubit.state;
    _holeIdController = TextEditingController(text: _cubit.state.draft.holeId);
    _holeIdFocus = FocusNode();
    _scrollController = ScrollController();
    _lifecycleListener = AppLifecycleListener(
      onPause: () => unawaited(_cubit.flushAutosave()),
    );
    unawaited(_initForm());
  }

  Future<void> _initForm() async {
    final workspace = _workspaceCubit;
    if (!_ownsCubit && workspace != null) {
      final alreadyActive = widget.id == null
          ? workspace.state.creatingNew && !_cubit.state.status.isInitial
          : !workspace.state.creatingNew &&
                workspace.state.selectedId == widget.id &&
                !_cubit.state.status.isInitial;
      if (alreadyActive) {
        return;
      }
      if (widget.id == null) {
        workspace.createNew();
      } else {
        workspace.selectActivity(widget.id!);
      }
    }
    await _cubit.load(widget.id);
    if (!mounted) return;
    if (widget.recoveredPhotoPath != null) {
      _cubit.restoreLostPhoto(widget.recoveredPhotoPath!);
    }
  }

  @override
  void didUpdateWidget(covariant ActivityFormPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      if (widget.id == null) {
        _workspaceCubit?.createNew();
      } else {
        _workspaceCubit?.selectActivity(widget.id!);
      }
      unawaited(_cubit.load(widget.id));
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _scrollController.dispose();
    _holeIdFocus.dispose();
    _holeIdController.dispose();
    if (_ownsCubit) {
      unawaited(_cubit.close());
    }
    super.dispose();
  }

  Future<void> _handlePop(ActivityFormState state) async {
    if (state.isDirty && state.draft.holeId.trim().isEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (_) => const DiscardDialogWidget(),
      );
      if (discard == true && mounted) {
        _workspaceCubit?.clearSelection();
        Navigator.of(context).pop();
      }
      return;
    }
    await _cubit.flushAutosave();
    if (mounted) {
      _workspaceCubit?.clearSelection();
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickPhoto(ImageSource source, int? draftId) async {
    if (source == ImageSource.camera) {
      final images = context.read<ImageService>();
      var status = await images.cameraStatus();
      if (!mounted) return;
      if (!status.isGranted && !status.isLimited) {
        final wasBlocked = status.isPermanentlyDenied;
        status =
            await Navigator.of(context).push<PermissionStatus>(
              MaterialPageRoute<PermissionStatus>(
                builder: (_) =>
                    CameraPermissionPage(permanentlyDenied: wasBlocked),
              ),
            ) ??
            status;
        if (mounted && !wasBlocked && status.isPermanentlyDenied) {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) =>
                  const CameraPermissionPage(permanentlyDenied: true),
            ),
          );
          return;
        }
        if (!mounted || (!status.isGranted && !status.isLimited)) return;
      }
      _setPendingPhotoTarget(draftId);
    }
    await _cubit.pickPhoto(source);
  }

  void _setPendingPhotoTarget(int? draftId) {
    try {
      final settings = context.read<SettingsService>();
      unawaited(settings.setPendingPhotoTarget(draftId));
    } catch (_) {
      // Optional in isolated widget tests without SettingsService.
    }
  }

  void _onSaveDraft() {
    _pendingSubmit = false;
    unawaited(_cubit.saveDraft());
  }

  void _onSubmit() {
    _pendingSubmit = true;
    unawaited(_cubit.submit());
  }

  void _announce(String message) {
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
    );
  }

  String _failureMessage(AppLocalizations l10n, FailureCode code) =>
      switch (code) {
        FailureCode.sensorUnavailable => l10n.sensorUnavailable,
        FailureCode.photoTooLarge => l10n.photoTooLarge,
        FailureCode.photoPermissionDenied => l10n.photoPermissionDenied,
        _ => l10n.errorGeneric,
      };

  void _focusFirstInvalid(Set<ActivityField> invalid) {
    if (invalid.isEmpty) return;
    const order = [
      ActivityField.activityDate,
      ActivityField.holeId,
      ActivityField.accelerometer,
      ActivityField.gyroscope,
      ActivityField.photo,
      ActivityField.workStatus,
    ];
    for (final field in order) {
      if (!invalid.contains(field)) continue;
      if (field == ActivityField.holeId) {
        _holeIdFocus.requestFocus();
      }
      final targetContext = _fieldKeys[field]?.currentContext;
      if (targetContext != null) {
        final disableAnimations =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (targetContext.mounted) {
            unawaited(
              Scrollable.ensureVisible(
                targetContext,
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                alignment: 0.1,
              ),
            );
          }
        });
      }
      break;
    }
  }

  Future<void> _showDuplicateDialog(DrillingActivityModel duplicate) async {
    if (_showingDuplicateDialog) return;
    _showingDuplicateDialog = true;
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => DuplicateDialogWidget(
        duplicate: duplicate,
        onOpenExisting: () => Navigator.of(dialogContext).pop('open'),
        onSaveAnyway: () => Navigator.of(dialogContext).pop('save'),
      ),
    );
    _showingDuplicateDialog = false;
    if (!mounted) return;
    _cubit.dismissDuplicate();
    if (action == 'open') {
      context.go('/activity/${duplicate.id}');
    } else if (action == 'save') {
      if (_pendingSubmit) {
        unawaited(_cubit.submit(ignoreDuplicate: true));
      } else {
        unawaited(_cubit.saveDraft(ignoreDuplicate: true));
      }
    }
  }

  void _onStateChanged(
    BuildContext context,
    ActivityFormState previous,
    ActivityFormState current,
  ) {
    final l10n = AppLocalizations.of(context);
    if (current.draft.holeId != _holeIdController.text) {
      _holeIdController.value = TextEditingValue(
        text: current.draft.holeId,
        selection: TextSelection.collapsed(offset: current.draft.holeId.length),
      );
    }

    for (final type in SensorType.values) {
      final finished =
          previous.capturing.contains(type) &&
          !current.capturing.contains(type) &&
          current.failure == null;
      if (!finished) continue;
      final reading = type == SensorType.accelerometer
          ? current.draft.accelerometer
          : current.draft.gyroscope;
      if (reading != null) {
        unawaited(HapticFeedback.mediumImpact());
        final unit = type == SensorType.accelerometer ? 'm/s²' : 'rad/s';
        _announce(
          l10n.xyz(
            reading.x.toStringAsFixed(3),
            reading.y.toStringAsFixed(3),
            reading.z.toStringAsFixed(3),
            unit,
          ),
        );
      }
    }

    if (current.failure != null && current.failure != previous.failure) {
      final message = _failureMessage(l10n, current.failure!.code);
      _announce(message);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }

    if (current.invalid.isNotEmpty && current.invalid != previous.invalid) {
      _focusFirstInvalid(current.invalid);
    }

    if (current.duplicate != null && current.duplicate != previous.duplicate) {
      unawaited(_showDuplicateDialog(current.duplicate!));
    }

    if (current.outcome != previous.outcome) {
      if (current.outcome == FormOutcome.savedDraft) {
        unawaited(HapticFeedback.mediumImpact());
        final time = DateFormat.Hm(
          l10n.localeName,
        ).format(current.lastSavedAt ?? DateTime.now());
        _announce(l10n.savedOnDevice(time));
        _workspaceCubit?.clearSelection();
        context.go('/?tab=offline');
      } else if (current.outcome == FormOutcome.submitted) {
        unawaited(HapticFeedback.mediumImpact());
        _workspaceCubit?.clearSelection();
        context.go('/?tab=online');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final sensors = context.read<SensorService>();

    return BlocProvider<ActivityFormCubit>.value(
      value: _cubit,
      child: BlocConsumer<ActivityFormCubit, ActivityFormState>(
        listener: (context, state) {
          _onStateChanged(context, _previousState, state);
          _previousState = state;
        },
        builder: (context, state) {
          final status = state.status;
          final canSaveInBar = status.isLoaded && !state.readOnly;
          final accel = state.draft.accelerometer;
          final gyro = state.draft.gyroscope;

          return PopScope(
            canPop: state.readOnly || !state.isDirty,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) {
                _workspaceCubit?.clearSelection();
              } else {
                unawaited(_handlePop(state));
              }
            },
            child: Scaffold(
              appBar: AppBar(
                automaticallyImplyLeading:
                    context.windowSize != WindowSize.expanded,
                title: Text(l10n.newActivity),
                actions: [
                  if (canSaveInBar)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.55,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: TextButton(
                          onPressed: state.isSaving ? null : _onSaveDraft,
                          child: Text(l10n.saveAsDraft),
                        ),
                      ),
                    ),
                ],
              ),
              body: switch (status) {
                ActivityFormStatus.initial || ActivityFormStatus.loading =>
                  const Center(child: CircularProgressIndicator()),
                ActivityFormStatus.empty => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.errorGeneric,
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                  ),
                ),
                ActivityFormStatus.error => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.errorGeneric,
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => unawaited(_cubit.load(widget.id)),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                ),
                ActivityFormStatus.loaded => SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  child: ConstrainedBodyWidget(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.readOnly) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.surfaceRaised,
                            border: Border.all(color: tokens.border),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l10n.readOnlySubmitted,
                            style: TextStyle(
                              fontSize: 14,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      DateFieldWidget(
                        key: _fieldKeys[ActivityField.activityDate],
                        date: state.draft.activityDate,
                        readOnly: state.readOnly,
                        errorText: state.invalid.contains(
                          ActivityField.activityDate,
                        )
                            ? l10n.required
                            : null,
                        onChanged: _cubit.setDate,
                      ),
                      const SizedBox(height: 16),
                      HoleIdFieldWidget(
                        key: _fieldKeys[ActivityField.holeId],
                        controller: _holeIdController,
                        focusNode: _holeIdFocus,
                        readOnly: state.readOnly,
                        errorText: state.invalid.contains(ActivityField.holeId)
                            ? l10n.required
                            : null,
                        onChanged: _cubit.setHoleId,
                      ),
                      if (state.duplicateNotice != null) ...[
                        const SizedBox(height: 8),
                        DuplicateNoticeWidget(
                          duplicate: state.duplicateNotice!,
                          onOpenExisting: () => context.go(
                            '/activity/${state.duplicateNotice!.id}',
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SensorCaptureWidget(
                        key: _fieldKeys[ActivityField.accelerometer],
                        title: l10n.accelerometer,
                        unit: 'm/s²',
                        reading: accel,
                        isCapturing: state.capturing.contains(
                          SensorType.accelerometer,
                        ),
                        isUnsteady:
                            accel != null &&
                            sensors.isUnsteady(
                              SensorType.accelerometer,
                              accel,
                            ),
                        tilt: accel == null ? null : sensors.tilt(accel),
                        readOnly: state.readOnly,
                        errorText:
                            state.invalid.contains(ActivityField.accelerometer)
                            ? l10n.required
                            : null,
                        onCapture: () =>
                            unawaited(_cubit.capture(SensorType.accelerometer)),
                      ),
                      const SizedBox(height: 16),
                      SensorCaptureWidget(
                        key: _fieldKeys[ActivityField.gyroscope],
                        title: l10n.gyroscope,
                        unit: 'rad/s',
                        reading: gyro,
                        isCapturing: state.capturing.contains(
                          SensorType.gyroscope,
                        ),
                        isUnsteady:
                            gyro != null &&
                            sensors.isUnsteady(SensorType.gyroscope, gyro),
                        readOnly: state.readOnly,
                        errorText:
                            state.invalid.contains(ActivityField.gyroscope)
                            ? l10n.required
                            : null,
                        onCapture: () =>
                            unawaited(_cubit.capture(SensorType.gyroscope)),
                      ),
                      const SizedBox(height: 16),
                      PhotoPickerWidget(
                        key: _fieldKeys[ActivityField.photo],
                        photoPath: state.draft.photoPath,
                        pickingPhoto: state.pickingPhoto,
                        readOnly: state.readOnly,
                        errorText: state.invalid.contains(ActivityField.photo)
                            ? l10n.required
                            : null,
                        onPickSource: (source) =>
                            unawaited(_pickPhoto(source, state.draft.id)),
                      ),
                      const SizedBox(height: 16),
                      WorkStatusDropdownWidget(
                        key: _fieldKeys[ActivityField.workStatus],
                        value: state.draft.workStatus,
                        readOnly: state.readOnly,
                        errorText:
                            state.invalid.contains(ActivityField.workStatus)
                            ? l10n.required
                            : null,
                        onChanged: _cubit.setWorkStatus,
                      ),
                      const SizedBox(height: 16),
                      SaveStatusLabelWidget(lastSavedAt: state.lastSavedAt),
                      if (!state.readOnly) ...[
                        const SizedBox(height: 16),
                        FormActionsWidget(
                          isSaving: state.isSaving,
                          onSaveDraft: _onSaveDraft,
                          onSubmit: _onSubmit,
                        ),
                      ],
                    ],
                  ),
                  ),
                ),
              },
            ),
          );
        },
      ),
    );
  }
}
