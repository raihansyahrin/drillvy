// Activity form page: this file is wiring only (lifecycle, cubit, handlers).
// Sections live in widgets/form/*, scroll state in form_scroll_controller.dart,
// and all form logic in ActivityFormCubit.
import 'dart:async';

import 'package:drillvy/core/layout/window_size_helper.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/theme/header_fade_background.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:drillvy/features/drilling/ui/pages/form_scroll_controller.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/draft_detail_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_app_bar.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_body.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_photo_flow.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_pop_scope.dart';
import 'package:drillvy/features/drilling/ui/widgets/form/form_status_views.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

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
  late final FormScrollController _scroll;
  late final AppLifecycleListener _lifecycleListener;
  final Map<ActivityField, GlobalKey> _fieldKeys = {
    for (final field in ActivityField.values) field: GlobalKey(),
  };
  late ActivityFormState _previousState;
  bool _pendingSubmit = false;
  bool _showingDuplicateDialog = false;
  // Route-based: /activity/:id opens the read-only detail, /edit the form.
  bool _started = false;
  bool _detailRoute = false;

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
    _holeIdController = TextEditingController(
      text: widget.id == null ? '' : _cubit.state.draft.holeId,
    );
    _holeIdFocus = FocusNode();
    _scroll = FormScrollController(context);
    _lifecycleListener = AppLifecycleListener(
      onPause: () => unawaited(_cubit.flushAutosave()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _detailRoute = _isDetailRoute();
    unawaited(_initForm());
  }

  bool _isDetailRoute() {
    try {
      final segments = GoRouterState.of(context).uri.pathSegments;
      return segments.length == 2 &&
          segments.first == 'activity' &&
          segments.last != 'new';
    } catch (_) {
      return false;
    }
  }

  Future<void> _initForm() async {
    final workspace = _workspaceCubit;
    if (!_ownsCubit && workspace != null) {
      final alreadyActive =
          widget.id != null &&
          !workspace.state.creatingNew &&
          workspace.state.selectedId == widget.id &&
          !_cubit.state.status.isInitial &&
          // The shared cubit keeps the mode of the last route; reload when
          // detail <-> edit changed (root cause of the dead Edit button).
          _cubit.state.readOnly == _detailRoute;
      if (alreadyActive) {
        return;
      }
      if (widget.id == null) {
        workspace.createNew();
      } else {
        workspace.selectActivity(widget.id!);
      }
    }
    await _cubit.load(widget.id, detail: _detailRoute);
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
        _holeIdController.clear();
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
    _scroll.dispose();
    _holeIdFocus.dispose();
    _holeIdController.dispose();
    if (_ownsCubit) {
      unawaited(_cubit.close());
    }
    super.dispose();
  }

  Future<void> _confirmDelete(String holeId) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (_) => DeleteDraftDialogWidget(holeId: holeId),
    );
    if (confirmed != true || !mounted) return;
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final overlay = Overlay.of(context, rootOverlay: true);
    final removed = await _cubit.deleteDraft();
    if (!removed || !mounted) return;
    _workspaceCubit?.clearSelection();
    // Announce before closing: the context is gone once the route pops.
    _announce('${l10n.deleted}. ${l10n.undo}');
    // Always land on the Home list, also when the detail was pushed.
    context.go('/?tab=offline');
    AppSnackbar.showWithOverlay(
      overlay,
      tokens: tokens,
      message: l10n.deleted,
      actionLabel: l10n.undo,
      onAction: () => unawaited(_cubit.undoDelete()),
    );
  }

  void _closeRoute() {
    _workspaceCubit?.clearSelection();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      // Back from edit shows the detail underneath: put the shared cubit back
      // in read-only mode with the saved record.
      if (!_detailRoute && !_ownsCubit && widget.id != null) {
        unawaited(_cubit.load(widget.id, detail: true));
      }
      navigator.pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go('/');
    }
  }

  Future<void> _handleClosePressed(ActivityFormState state) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (state.needsDiscardConfirm) {
      final action = await showAppDialog<DiscardAction>(
        context: context,
        builder: (_) => DiscardDialogWidget(hasHoleId: state.hasHoleId),
      );
      if (!mounted) return;
      if (action == DiscardAction.saveDraft && state.hasHoleId) {
        _onSaveDraft();
      } else if (action == DiscardAction.discard) {
        // Restore the database before the route closes, so the detail reloads the original.
        await _cubit.discardChanges();
        if (mounted) _closeRoute();
      }
      return;
    }
    if (mounted) {
      _closeRoute();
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

  /// Scrolls the card of [field] into view and focuses it when it is a text field.
  void _jumpToField(ActivityField field) {
    if (field == ActivityField.holeId) {
      _holeIdFocus.requestFocus();
    }
    final targetContext = _fieldKeys[field]?.currentContext;
    if (targetContext == null) return;
    _scroll.revealField(targetContext);
  }

  void _goToFirstMissingField() {
    final first = _cubit.state.firstMissingField;
    if (first != null) _jumpToField(first);
  }

  Future<void> _showDuplicateDialog(DrillingActivityModel duplicate) async {
    if (_showingDuplicateDialog) return;
    _showingDuplicateDialog = true;
    final action = await showAppDialog<String>(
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
      AppSnackbar.show(context, message: message);
    }

    if (current.invalid.isNotEmpty && current.invalid != previous.invalid) {
      final first = current.firstInvalidField;
      if (first != null) _jumpToField(first);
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
        AppSnackbar.showConfirmation(context, message: l10n.draftSavedSnackbar);
        _workspaceCubit?.clearSelection();
        context.go('/?tab=offline');
      } else if (current.outcome == FormOutcome.submitted) {
        unawaited(HapticFeedback.mediumImpact());
        AppSnackbar.showConfirmation(context, message: l10n.submittedSnackbar);
        _workspaceCubit?.clearSelection();
        context.go('/?tab=online');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final showLeadingClose = context.windowSize != WindowSize.expanded;
    // R7-10: the bottom fade and scroll-down arrow sit above the keyboard.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final scaffold = Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: FormAppBar(
        id: widget.id,
        showLeadingClose: showLeadingClose,
        onClose: () => unawaited(_handleClosePressed(_cubit.state)),
        onDelete: (holeId) => unawaited(_confirmDelete(holeId)),
      ),
      body: HeaderFadeBackground(
        child: SafeArea(
          top: true,
          bottom: false,
          child:
              BlocSelector<
                ActivityFormCubit,
                ActivityFormState,
                ActivityFormStatus
              >(
                selector: (state) => state.status,
                builder: (context, status) => switch (status) {
                  ActivityFormStatus.initial ||
                  ActivityFormStatus.loading => const FormSkeleton(),
                  ActivityFormStatus.empty => const FormStatusMessage(),
                  ActivityFormStatus.error => FormStatusMessage(
                    onRetry: () =>
                        unawaited(_cubit.load(widget.id, detail: _detailRoute)),
                  ),
                  ActivityFormStatus.loaded => FormBody(
                    scroll: _scroll,
                    keyboardOpen: keyboardOpen,
                    fieldKeys: _fieldKeys,
                    holeIdController: _holeIdController,
                    holeIdFocus: _holeIdFocus,
                    onPickPhoto: (source, draftId) => unawaited(
                      pickFormPhoto(context, _cubit, source, draftId),
                    ),
                    onGoToMissing: _goToFirstMissingField,
                    onSubmit: _onSubmit,
                    onSaveDraft: _onSaveDraft,
                  ),
                },
              ),
        ),
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(Theme.of(context).brightness),
      child: BlocProvider<ActivityFormCubit>.value(
        value: _cubit,
        child: BlocListener<ActivityFormCubit, ActivityFormState>(
          listener: (context, state) {
            _onStateChanged(context, _previousState, state);
            _previousState = state;
          },
          child: FormPopScope(
            onHandlePop: () => unawaited(_handleClosePressed(_cubit.state)),
            onClearSelection: () => _workspaceCubit?.clearSelection(),
            child: scaffold,
          ),
        ),
      ),
    );
  }
}
