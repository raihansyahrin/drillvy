import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:drillvy/core/layout/window_size_helper.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/theme/header_fade_background.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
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
import 'package:drillvy/features/drilling/ui/widgets/draft_detail_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_notice_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/read_only_detail_body.dart';
import 'package:drillvy/features/drilling/ui/widgets/save_status_label_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
  // Progress header: shown at offset 0 and on scroll up, hidden on scroll down
  // and 1.5 s after an upward scroll stops.
  final ValueNotifier<bool> _headerShown = ValueNotifier<bool>(true);
  double _headerHeight = 0;
  double _lastOffset = 0;
  double _upTravel = 0;
  bool _programmaticScroll = false;
  Timer? _headerHideTimer;
  late final ValueNotifier<bool> _showBottomFade;
  late final ValueNotifier<bool> _showScrollDown;
  final GlobalKey _submitKey = GlobalKey();
  double? _submitTop;
  // Read live at hit-test time, so a tap right after a scroll never hits a
  // hidden or stale arrow.
  bool _scrollDownActive = false;
  double _submitHeight = 0;
  double _pixelsAtMeasure = 0;
  late final AppLifecycleListener _lifecycleListener;
  bool _bottomFadeScheduled = false;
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

  static int _filledFieldCount(ActivityDraftModel draft) {
    var count = 0;
    if (draft.activityDate != null) count++;
    if (draft.holeId.trim().isNotEmpty) count++;
    if (draft.accelerometer != null) count++;
    if (draft.gyroscope != null) count++;
    if (draft.photoPath != null && draft.photoPath!.isNotEmpty) count++;
    if (draft.workStatus != null) count++;
    return count;
  }

  static Set<ActivityField> _missingFields(ActivityDraftModel draft) => {
    if (draft.activityDate == null) ActivityField.activityDate,
    if (draft.holeId.trim().isEmpty) ActivityField.holeId,
    if (draft.accelerometer == null) ActivityField.accelerometer,
    if (draft.gyroscope == null) ActivityField.gyroscope,
    if (draft.photoPath == null || draft.photoPath!.isEmpty)
      ActivityField.photo,
    if (draft.workStatus == null) ActivityField.workStatus,
  };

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
    _showBottomFade = ValueNotifier<bool>(false);
    _showScrollDown = ValueNotifier<bool>(false);
    _scrollController = ScrollController()
      ..addListener(_updateBottomFade)
      ..addListener(_onHeaderScroll);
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
    _headerHideTimer?.cancel();
    _headerShown.dispose();
    _scrollController
      ..removeListener(_updateBottomFade)
      ..removeListener(_onHeaderScroll)
      ..dispose();
    _showBottomFade.dispose();
    _showScrollDown.dispose();
    _holeIdFocus.dispose();
    _holeIdController.dispose();
    if (_ownsCubit) {
      unawaited(_cubit.close());
    }
    super.dispose();
  }

  void _setHeaderHeight(double h) {
    if (mounted && h != _headerHeight) setState(() => _headerHeight = h);
  }

  void _showHeaderTemporarily() {
    _headerShown.value = true;
    _headerHideTimer?.cancel();
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _headerHideTimer = Timer(const Duration(milliseconds: 1500), () {
        if (_scrollController.hasClients && _scrollController.offset > 0) {
          _headerShown.value = false;
        }
      });
    }
  }

  void _onHeaderScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final delta = pos.pixels - _lastOffset;
    _lastOffset = pos.pixels;
    if (pos.pixels <= 0) {
      _headerHideTimer?.cancel();
      _upTravel = 0;
      _headerShown.value = true;
    } else if (_programmaticScroll) {
      return;
    } else if (delta > 0) {
      _upTravel = 0;
      _headerHideTimer?.cancel();
      _headerShown.value = false;
    } else if (delta < 0 && pos.pixels < pos.maxScrollExtent) {
      _upTravel -= delta;
      if (_upTravel > 8) _showHeaderTemporarily();
    }
  }

  void _updateBottomFade() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final shouldShow =
        pos.maxScrollExtent > 0 && pos.pixels < pos.maxScrollExtent - 4;
    if (_showBottomFade.value != shouldShow) {
      _showBottomFade.value = shouldShow;
    }
    // The arrow must never cover the Submit button it would hide.
    final showArrow = shouldShow && !_submitInArrowZone();
    _scrollDownActive = showArrow;
    if (_showScrollDown.value != showArrow) {
      _showScrollDown.value = showArrow;
    }
  }

  // Measured after layout; scrolling only moves it, so the current position
  // is derived from the pixels at measurement. Keeps the check in sync with
  // the scroll listener, without waiting a frame.
  void _measureSubmit() {
    final box = _submitKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      _submitTop = null;
      return;
    }
    _submitTop = box.localToGlobal(Offset.zero).dy;
    _submitHeight = box.size.height;
    _pixelsAtMeasure = _scrollController.hasClients
        ? _scrollController.position.pixels
        : 0;
  }

  bool _submitInArrowZone() {
    final top0 = _submitTop;
    if (top0 == null || !_scrollController.hasClients) return false;
    final top = top0 - (_scrollController.position.pixels - _pixelsAtMeasure);
    final bottom = top + _submitHeight;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    // Arrow occupies the bottom 80 dp (24 dp inset + 56 dp tap area).
    return top < viewportHeight && bottom > viewportHeight - 80;
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _scrollController.jumpTo(max);
    } else {
      unawaited(
        _scrollController.animateTo(
          max,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  void _scheduleBottomFadeUpdate() {
    if (_bottomFadeScheduled) return;
    _bottomFadeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bottomFadeScheduled = false;
      _measureSubmit();
      _updateBottomFade();
    });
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
    if (!state.readOnly && state.isDirty) {
      final hasHoleId = state.draft.holeId.trim().isNotEmpty;
      final action = await showAppDialog<DiscardAction>(
        context: context,
        builder: (_) => DiscardDialogWidget(hasHoleId: hasHoleId),
      );
      if (!mounted) return;
      if (action == DiscardAction.saveDraft && hasHoleId) {
        _onSaveDraft();
      } else if (action == DiscardAction.discard) {
        _closeRoute();
      }
      return;
    }
    if (mounted) {
      _closeRoute();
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

  static const _fieldOrder = ActivityField.values;

  void _focusFirstInvalid(Set<ActivityField> invalid) {
    for (final field in _fieldOrder) {
      if (invalid.contains(field)) {
        _jumpToField(field);
        return;
      }
    }
  }

  /// Scrolls the card of [field] into view and focuses it when it is a text field.
  void _jumpToField(ActivityField field) {
    if (field == ActivityField.holeId) {
      _holeIdFocus.requestFocus();
    }
    final targetContext = _fieldKeys[field]?.currentContext;
    if (targetContext == null) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (targetContext.mounted) {
        _programmaticScroll = true;
        await Scrollable.ensureVisible(
          targetContext,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 250),
          alignment: 0.1,
        );
        _programmaticScroll = false;
        if (!mounted) return;
        if (_scrollController.hasClients) {
          _lastOffset = _scrollController.offset;
        }
        _showHeaderTemporarily();
      }
    });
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
        AppSnackbar.show(context, message: l10n.draftSavedSnackbar);
        _workspaceCubit?.clearSelection();
        context.go('/?tab=offline');
      } else if (current.outcome == FormOutcome.submitted) {
        unawaited(HapticFeedback.mediumImpact());
        AppSnackbar.show(context, message: l10n.submittedSnackbar);
        _workspaceCubit?.clearSelection();
        context.go('/?tab=online');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final sensors = context.read<SensorService>();
    final showLeadingClose = context.windowSize != WindowSize.expanded;

    final scaffold = Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 0,
        leadingWidth: showLeadingClose ? 56 : null,
        leading: showLeadingClose
            ? BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
                selector: (state) => state.readOnly,
                builder: (context, readOnly) {
                  final isCreate = widget.id == null && !readOnly;
                  final icon = AppIcon(
                    isCreate ? AppIcons.xmark : AppIcons.navArrowLeft,
                    size: AppTokens.icon24,
                    color: tokens.textPrimary,
                  );
                  final tooltip = isCreate
                      ? MaterialLocalizations.of(context).closeButtonTooltip
                      : MaterialLocalizations.of(context).backButtonTooltip;
                  void onPressed() =>
                      unawaited(_handleClosePressed(_cubit.state));
                  // The read-only detail uses the kit icon button; the form keeps IconButton.
                  if (readOnly) {
                    return AppIconButton(
                      icon: icon,
                      tooltip: tooltip,
                      onPressed: onPressed,
                    );
                  }
                  return IconButton(
                    style: IconButton.styleFrom(
                      minimumSize: const Size(56, 56),
                    ),
                    icon: icon,
                    tooltip: tooltip,
                    onPressed: onPressed,
                  );
                },
              )
            : null,
        title: Padding(
          padding: EdgeInsets.only(
            left: showLeadingClose ? AppTokens.space4 : AppTokens.space20,
            right: AppTokens.space16,
          ),
          child: BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
            selector: (state) => state.readOnly,
            builder: (context, readOnly) => Text(
              readOnly
                  ? l10n.recordDetailTitle
                  : (widget.id == null
                        ? l10n.newActivity
                        : l10n.editDraftTitle),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ),
        actions: [
          BlocSelector<
            ActivityFormCubit,
            ActivityFormState,
            ({bool show, int? id, String holeId})
          >(
            selector: (state) => (
              show:
                  state.readOnly &&
                  state.submittedAt == null &&
                  state.draft.id != null,
              id: state.draft.id,
              holeId: state.draft.holeId,
            ),
            builder: (context, bar) {
              if (!bar.show) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(right: AppTokens.space12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconButton(
                      tooltip: l10n.editAction,
                      icon: AppIcon(
                        AppIcons.editPencil,
                        size: AppTokens.icon24,
                        color: tokens.textPrimary,
                      ),
                      boxColor: tokens.fieldFill,
                      onPressed: () => context.go('/activity/${bar.id}/edit'),
                    ),
                    AppIconButton(
                      tooltip: l10n.deleteAction,
                      icon: AppIcon(
                        AppIcons.trash,
                        size: AppTokens.icon24,
                        color: tokens.destructive,
                      ),
                      boxColor: tokens.fieldFill,
                      onPressed: () => unawaited(_confirmDelete(bar.holeId)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: HeaderFadeBackground(
        child: SafeArea(
          top: true,
          bottom: false,
          child: BlocSelector<ActivityFormCubit, ActivityFormState, ActivityFormStatus>(
            selector: (state) => state.status,
            builder: (context, status) => switch (status) {
              ActivityFormStatus.initial ||
              ActivityFormStatus.loading => const _FormSkeleton(),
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
                      AppButton(
                        label: l10n.retry,
                        onPressed: () => unawaited(
                          _cubit.load(widget.id, detail: _detailRoute),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ActivityFormStatus.loaded => Stack(
                children: [
                  Positioned.fill(
                    child: Stack(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () =>
                              FocusManager.instance.primaryFocus?.unfocus(),
                          child: NotificationListener<ScrollMetricsNotification>(
                            onNotification: (_) {
                              _scheduleBottomFadeUpdate();
                              return false;
                            },
                            child: Scrollbar(
                              controller: _scrollController,
                              thumbVisibility: true,
                              thickness: 4,
                              // Radius 2-3 dp: tiny bar/indicator corner, no token.
                              radius: const Radius.circular(2),
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                padding: EdgeInsets.fromLTRB(
                                  AppTokens.space20,
                                  AppTokens.space8 + _headerHeight,
                                  AppTokens.space20,
                                  AppTokens.space24 +
                                      MediaQuery.paddingOf(context).bottom,
                                ),
                                child: ConstrainedBodyWidget(
                                  child: BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
                                    selector: (state) => state.readOnly,
                                    builder: (context, readOnly) {
                                      if (readOnly) {
                                        return BlocSelector<
                                          ActivityFormCubit,
                                          ActivityFormState,
                                          ({
                                            ActivityDraftModel draft,
                                            DateTime? submittedAt,
                                            DateTime? lastSavedAt,
                                          })
                                        >(
                                          selector: (state) => (
                                            draft: state.draft,
                                            submittedAt: state.submittedAt,
                                            lastSavedAt: state.lastSavedAt,
                                          ),
                                          builder: (context, data) =>
                                              ReadOnlyDetailBody(
                                                draft: data.draft,
                                                isSubmitted:
                                                    data.submittedAt != null,
                                                timestamp:
                                                    data.submittedAt ??
                                                    data.lastSavedAt,
                                              ),
                                        );
                                      }
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          BlocBuilder<
                                            ActivityFormCubit,
                                            ActivityFormState
                                          >(
                                            buildWhen: (prev, curr) =>
                                                prev.draft.activityDate !=
                                                    curr.draft.activityDate ||
                                                prev.readOnly !=
                                                    curr.readOnly ||
                                                prev.invalid.contains(
                                                      ActivityField
                                                          .activityDate,
                                                    ) !=
                                                    curr.invalid.contains(
                                                      ActivityField
                                                          .activityDate,
                                                    ),
                                            builder: (context, state) =>
                                                DateFieldWidget(
                                                  key:
                                                      _fieldKeys[ActivityField
                                                          .activityDate],
                                                  date:
                                                      state.draft.activityDate,
                                                  readOnly: state.readOnly,
                                                  errorText:
                                                      state.invalid.contains(
                                                        ActivityField
                                                            .activityDate,
                                                      )
                                                      ? l10n.required
                                                      : null,
                                                  onChanged: _cubit.setDate,
                                                ),
                                          ),
                                          const SizedBox(height: 12),
                                          BlocBuilder<
                                            ActivityFormCubit,
                                            ActivityFormState
                                          >(
                                            buildWhen: (prev, curr) =>
                                                prev.readOnly !=
                                                    curr.readOnly ||
                                                prev.suggestedHoleId !=
                                                    curr.suggestedHoleId ||
                                                prev.invalid.contains(
                                                      ActivityField.holeId,
                                                    ) !=
                                                    curr.invalid.contains(
                                                      ActivityField.holeId,
                                                    ),
                                            builder: (context, state) =>
                                                HoleIdFieldWidget(
                                                  key:
                                                      _fieldKeys[ActivityField
                                                          .holeId],
                                                  controller: _holeIdController,
                                                  focusNode: _holeIdFocus,
                                                  suggestedHoleId:
                                                      state.suggestedHoleId,
                                                  readOnly: state.readOnly,
                                                  errorText:
                                                      state.invalid.contains(
                                                        ActivityField.holeId,
                                                      )
                                                      ? l10n.required
                                                      : null,
                                                  onChanged: _cubit.setHoleId,
                                                ),
                                          ),
                                          BlocSelector<
                                            ActivityFormCubit,
                                            ActivityFormState,
                                            DrillingActivityModel?
                                          >(
                                            selector: (state) =>
                                                state.duplicateNotice,
                                            builder: (context, duplicateNotice) {
                                              if (duplicateNotice == null) {
                                                return const SizedBox.shrink();
                                              }
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 8,
                                                ),
                                                child: DuplicateNoticeWidget(
                                                  duplicate: duplicateNotice,
                                                  onOpenExisting: () => context.go(
                                                    '/activity/${duplicateNotice.id}',
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 12),
                                          BlocBuilder<
                                            ActivityFormCubit,
                                            ActivityFormState
                                          >(
                                            buildWhen: (prev, curr) =>
                                                prev.draft.accelerometer !=
                                                    curr.draft.accelerometer ||
                                                prev.capturing.contains(
                                                      SensorType.accelerometer,
                                                    ) !=
                                                    curr.capturing.contains(
                                                      SensorType.accelerometer,
                                                    ) ||
                                                prev.readOnly !=
                                                    curr.readOnly ||
                                                prev.invalid.contains(
                                                      ActivityField
                                                          .accelerometer,
                                                    ) !=
                                                    curr.invalid.contains(
                                                      ActivityField
                                                          .accelerometer,
                                                    ),
                                            builder: (context, state) {
                                              final accel =
                                                  state.draft.accelerometer;
                                              return SensorCaptureWidget(
                                                key:
                                                    _fieldKeys[ActivityField
                                                        .accelerometer],
                                                title: l10n.accelerometer,
                                                unit: 'm/s²',
                                                scale: 10.0,
                                                reading: accel,
                                                isCapturing: state.capturing
                                                    .contains(
                                                      SensorType.accelerometer,
                                                    ),
                                                isUnsteady:
                                                    accel != null &&
                                                    sensors.isUnsteady(
                                                      SensorType.accelerometer,
                                                      accel,
                                                    ),
                                                readOnly: state.readOnly,
                                                errorText:
                                                    state.invalid.contains(
                                                      ActivityField
                                                          .accelerometer,
                                                    )
                                                    ? l10n.required
                                                    : null,
                                                onCapture: () => unawaited(
                                                  _cubit.capture(
                                                    SensorType.accelerometer,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 12),
                                          BlocBuilder<
                                            ActivityFormCubit,
                                            ActivityFormState
                                          >(
                                            buildWhen: (prev, curr) =>
                                                prev.draft.gyroscope !=
                                                    curr.draft.gyroscope ||
                                                prev.capturing.contains(
                                                      SensorType.gyroscope,
                                                    ) !=
                                                    curr.capturing.contains(
                                                      SensorType.gyroscope,
                                                    ) ||
                                                prev.readOnly !=
                                                    curr.readOnly ||
                                                prev.invalid.contains(
                                                      ActivityField.gyroscope,
                                                    ) !=
                                                    curr.invalid.contains(
                                                      ActivityField.gyroscope,
                                                    ),
                                            builder: (context, state) {
                                              final gyro =
                                                  state.draft.gyroscope;
                                              return SensorCaptureWidget(
                                                key:
                                                    _fieldKeys[ActivityField
                                                        .gyroscope],
                                                title: l10n.gyroscope,
                                                unit: 'rad/s',
                                                scale: 5.0,
                                                reading: gyro,
                                                isCapturing: state.capturing
                                                    .contains(
                                                      SensorType.gyroscope,
                                                    ),
                                                isUnsteady:
                                                    gyro != null &&
                                                    sensors.isUnsteady(
                                                      SensorType.gyroscope,
                                                      gyro,
                                                    ),
                                                readOnly: state.readOnly,
                                                errorText:
                                                    state.invalid.contains(
                                                      ActivityField.gyroscope,
                                                    )
                                                    ? l10n.required
                                                    : null,
                                                onCapture: () => unawaited(
                                                  _cubit.capture(
                                                    SensorType.gyroscope,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 12),
                                          BlocBuilder<
                                            ActivityFormCubit,
                                            ActivityFormState
                                          >(
                                            buildWhen: (prev, curr) =>
                                                prev.draft.photoPath !=
                                                    curr.draft.photoPath ||
                                                prev.pickingPhoto !=
                                                    curr.pickingPhoto ||
                                                prev.readOnly !=
                                                    curr.readOnly ||
                                                prev.invalid.contains(
                                                      ActivityField.photo,
                                                    ) !=
                                                    curr.invalid.contains(
                                                      ActivityField.photo,
                                                    ),
                                            builder: (context, state) =>
                                                PhotoPickerWidget(
                                                  key:
                                                      _fieldKeys[ActivityField
                                                          .photo],
                                                  photoPath:
                                                      state.draft.photoPath,
                                                  pickingPhoto:
                                                      state.pickingPhoto,
                                                  readOnly: state.readOnly,
                                                  errorText:
                                                      state.invalid.contains(
                                                        ActivityField.photo,
                                                      )
                                                      ? l10n.required
                                                      : null,
                                                  onPickSource: (source) =>
                                                      unawaited(
                                                        _pickPhoto(
                                                          source,
                                                          state.draft.id,
                                                        ),
                                                      ),
                                                  onRemove: () => unawaited(
                                                    _cubit.removePhoto(),
                                                  ),
                                                ),
                                          ),
                                          const SizedBox(height: 12),
                                          BlocBuilder<
                                            ActivityFormCubit,
                                            ActivityFormState
                                          >(
                                            buildWhen: (prev, curr) =>
                                                prev.draft.workStatus !=
                                                    curr.draft.workStatus ||
                                                prev.readOnly !=
                                                    curr.readOnly ||
                                                prev.invalid.contains(
                                                      ActivityField.workStatus,
                                                    ) !=
                                                    curr.invalid.contains(
                                                      ActivityField.workStatus,
                                                    ),
                                            builder: (context, state) =>
                                                WorkStatusDropdownWidget(
                                                  key:
                                                      _fieldKeys[ActivityField
                                                          .workStatus],
                                                  value: state.draft.workStatus,
                                                  readOnly: state.readOnly,
                                                  errorText:
                                                      state.invalid.contains(
                                                        ActivityField
                                                            .workStatus,
                                                      )
                                                      ? l10n.required
                                                      : null,
                                                  onChanged:
                                                      _cubit.setWorkStatus,
                                                ),
                                          ),
                                          BlocSelector<
                                            ActivityFormCubit,
                                            ActivityFormState,
                                            ({
                                              bool readOnly,
                                              bool isSaving,
                                              int filled,
                                            })
                                          >(
                                            selector: (state) => (
                                              readOnly: state.readOnly,
                                              isSaving: state.isSaving,
                                              filled: _filledFieldCount(
                                                state.draft,
                                              ),
                                            ),
                                            builder: (context, actions) {
                                              if (actions.readOnly) {
                                                return const SizedBox.shrink();
                                              }
                                              return Padding(
                                                key: _submitKey,
                                                padding: const EdgeInsets.only(
                                                  top: AppTokens.space16,
                                                ),
                                                child: FormActionsWidget(
                                                  isSaving: actions.isSaving,
                                                  remainingCount:
                                                      6 - actions.filled,
                                                  onSubmit: _onSubmit,
                                                  onSaveDraft: _onSaveDraft,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 160,
                          child: IgnorePointer(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _showBottomFade,
                              builder: (context, visible, _) {
                                if (!visible) return const SizedBox.shrink();
                                return _ScrollChrome(
                                  shown: _headerShown,
                                  child: RepaintBoundary(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            tokens.surface.withValues(alpha: 0),
                                            Color.alphaBlend(
                                              tokens.primary.withValues(
                                                alpha: 0.18,
                                              ),
                                              tokens.surface,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 24,
                          child: _ScrollDownHitGate(
                            canHit: () =>
                                _scrollDownActive && _headerShown.value,
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _showScrollDown,
                              builder: (context, visible, _) {
                                if (!visible) return const SizedBox.shrink();
                                return _ScrollChrome(
                                  shown: _headerShown,
                                  child: Center(
                                    child: Semantics(
                                      button: true,
                                      label: l10n.scrollToBottom,
                                      excludeSemantics: true,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: _scrollToBottom,
                                        child: SizedBox.square(
                                          dimension: 56,
                                          child: Center(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: tokens.fieldFill,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: tokens.hairline,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                          alpha: 0.18,
                                                        ),
                                                    blurRadius: 12,
                                                    offset: const Offset(0, 4),
                                                  ),
                                                ],
                                              ),
                                              child: SizedBox.square(
                                                dimension: 56,
                                                child: Center(
                                                  child: AppIcon(
                                                    AppIcons.arrowDown,
                                                    size: AppTokens.icon20,
                                                    color: tokens.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Sticky progress header (create/edit only). Floats over the
                  // content: it hides on scroll down and shows on scroll up.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child:
                        BlocSelector<
                          ActivityFormCubit,
                          ActivityFormState,
                          bool
                        >(
                          selector: (state) => state.readOnly,
                          builder: (context, readOnly) => _ReportHeight(
                            onHeight: _setHeaderHeight,
                            child: readOnly
                                ? const SizedBox.shrink()
                                : ClipRect(
                                    child: ValueListenableBuilder<bool>(
                                      valueListenable: _headerShown,
                                      builder: (context, shown, child) {
                                        final d =
                                            MediaQuery.disableAnimationsOf(
                                              context,
                                            )
                                            ? Duration.zero
                                            : const Duration(milliseconds: 180);
                                        return IgnorePointer(
                                          ignoring: !shown,
                                          child: ExcludeSemantics(
                                            excluding: !shown,
                                            child: AnimatedSlide(
                                              offset: Offset(0, shown ? 0 : -1),
                                              duration: d,
                                              curve: Curves.easeOut,
                                              child: AnimatedOpacity(
                                                opacity: shown ? 1 : 0,
                                                duration: d,
                                                curve: Curves.easeOut,
                                                child: child,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      child: _FormProgressHeader(
                                        missingSelector: _missingFields,
                                        onJump: _jumpToField,
                                        scroll: _scrollController,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                  ),
                ],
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
          child: _FormPopScope(
            onHandlePop: () => unawaited(_handleClosePressed(_cubit.state)),
            onClearSelection: () => _workspaceCubit?.clearSelection(),
            child: scaffold,
          ),
        ),
      ),
    );
  }
}

// Shimmer shaped like the form: progress header plus four field blocks.
class _FormSkeleton extends StatelessWidget {
  const _FormSkeleton();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      label: l10n.loading,
      excludeSemantics: true,
      child: AppSkeletonScope(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space20,
            AppTokens.space8,
            AppTokens.space20,
            AppTokens.space24,
          ),
          children: const [
            AppSkeleton(
              width: 120,
              height: 14,
              borderRadius: AppTokens.radius8,
            ),
            SizedBox(height: AppTokens.space12),
            // Radius 2-3 dp: tiny bar/indicator corner, no token.
            AppSkeleton(height: 6, borderRadius: 3),
            SizedBox(height: AppTokens.space16),
            AppSkeleton(height: 72, borderRadius: AppTokens.radius16),
            SizedBox(height: AppTokens.space12),
            AppSkeleton(height: 96, borderRadius: AppTokens.radius24),
            SizedBox(height: AppTokens.space12),
            AppSkeleton(height: 96, borderRadius: AppTokens.radius24),
            SizedBox(height: AppTokens.space12),
            AppSkeleton(height: 96, borderRadius: AppTokens.radius24),
          ],
        ),
      ),
    );
  }
}

class _ScrollDownHitGate extends SingleChildRenderObjectWidget {
  const _ScrollDownHitGate({required this.canHit, required super.child});

  final bool Function() canHit;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderScrollDownHitGate(canHit);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderScrollDownHitGate renderObject,
  ) => renderObject.canHit = canHit;
}

class _RenderScrollDownHitGate extends RenderProxyBox {
  _RenderScrollDownHitGate(this.canHit);

  bool Function() canHit;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      canHit() && super.hitTest(result, position: position);
}

class _FormProgressHeader extends StatelessWidget {
  const _FormProgressHeader({
    required this.missingSelector,
    required this.onJump,
    required this.scroll,
  });

  final Set<ActivityField> Function(ActivityDraftModel draft) missingSelector;
  final ValueChanged<ActivityField> onJump;
  final ScrollController scroll;

  static String _name(AppLocalizations l10n, ActivityField field) =>
      switch (field) {
        ActivityField.activityDate => l10n.fieldDate,
        ActivityField.holeId => l10n.fieldHoleId,
        ActivityField.accelerometer => l10n.accelerometer,
        ActivityField.gyroscope => l10n.gyroscope,
        ActivityField.photo => l10n.photoLabel,
        ActivityField.workStatus => l10n.fieldStatus,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final stackLabels = MediaQuery.textScalerOf(context).scale(13) >= 20;

    final countWidget =
        BlocSelector<ActivityFormCubit, ActivityFormState, Set<ActivityField>>(
          selector: (state) => missingSelector(state.draft),
          builder: (context, missing) => Text(
            l10n.fieldsCompleteCount(
              ActivityField.values.length - missing.length,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: tokens.textSecondary),
          ),
        );
    // Saved time sits at the right edge of the card rail.
    final savedWidget = Align(
      alignment: AlignmentDirectional.centerEnd,
      child: BlocSelector<ActivityFormCubit, ActivityFormState, DateTime?>(
        selector: (state) => state.lastSavedAt,
        builder: (context, lastSavedAt) =>
            SaveStatusLabelWidget(lastSavedAt: lastSavedAt),
      ),
    );

    final instant = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        // Glass: transparent at offset 0 (the page gradient shows through),
        // blur + light tint once cards scroll under the header. Never a solid
        // surface colour.
        Positioned.fill(
          child: ListenableBuilder(
            listenable: scroll,
            builder: (context, _) => AnimatedOpacity(
              key: const ValueKey('progress-header-bg'),
              opacity: scroll.hasClients && scroll.offset > 0 ? 1 : 0,
              duration: instant
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.surface.withValues(alpha: 0.35),
                      border: Border(
                        bottom: BorderSide(color: tokens.hairline),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space20,
            AppTokens.space4,
            AppTokens.space20,
            0,
          ),
          child:
              BlocSelector<
                ActivityFormCubit,
                ActivityFormState,
                Set<ActivityField>
              >(
                selector: (state) => missingSelector(state.draft),
                builder: (context, missing) {
                  final names = [
                    for (final f in ActivityField.values)
                      if (missing.contains(f)) _name(l10n, f),
                  ];
                  final firstMissing = ActivityField.values
                      .where(missing.contains)
                      .firstOrNull;
                  final missingWidget = Semantics(
                    button: firstMissing != null,
                    label: firstMissing == null ? null : l10n.goToMissingField,
                    excludeSemantics: firstMissing != null,
                    child: InkWell(
                      onTap: firstMissing == null
                          ? null
                          : () => onJump(firstMissing),
                      child: Text(
                        firstMissing == null
                            ? l10n.progressAllFilled
                            : l10n.progressMissing(names.join(', ')),
                        key: const ValueKey('progress-missing-line'),
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Row 1: count left, missing text middle, saved right.
                      if (stackLabels) ...[
                        Row(
                          children: [
                            Flexible(child: countWidget),
                            const SizedBox(width: 8),
                            Expanded(child: savedWidget),
                          ],
                        ),
                        missingWidget,
                      ] else
                        Row(
                          children: [
                            countWidget,
                            const SizedBox(width: 8),
                            Expanded(child: missingWidget),
                            const SizedBox(width: 8),
                            Flexible(child: savedWidget),
                          ],
                        ),
                      // Segment i = card i. Hollow = missing. Each has a 48 dp
                      // hit area that jumps to its card.
                      Row(
                        children: [
                          for (final field in ActivityField.values) ...[
                            if (field != ActivityField.values.first)
                              const SizedBox(width: 5),
                            Expanded(
                              child: Semantics(
                                button: true,
                                label: missing.contains(field)
                                    ? l10n.progressSegmentMissing(
                                        _name(l10n, field),
                                      )
                                    : l10n.progressSegmentFilled(
                                        _name(l10n, field),
                                      ),
                                excludeSemantics: true,
                                child: InkResponse(
                                  key: ValueKey('progress-${field.name}'),
                                  onTap: () => onJump(field),
                                  child: SizedBox(
                                    height: 48,
                                    child: Center(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: missing.contains(field)
                                              ? tokens.hairline
                                              : tokens.primary,
                                          // Radius 2-3 dp: tiny bar/indicator corner, no token.
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                        ),
                                        child: const SizedBox(
                                          height: 5,
                                          width: double.infinity,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  );
                },
              ),
        ),
      ],
    );
  }
}

/// Fades [child] in/out by [shown] (180 ms, none with disableAnimations) and
/// ignores taps while hidden.
class _ScrollChrome extends StatelessWidget {
  const _ScrollChrome({required this.shown, required this.child});

  final ValueNotifier<bool> shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: shown,
    child: child,
    builder: (context, on, child) => IgnorePointer(
      ignoring: !on,
      child: AnimatedOpacity(
        opacity: on ? 1 : 0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: child,
      ),
    ),
  );
}

/// Reports its child's height after layout (one frame later).
class _ReportHeight extends SingleChildRenderObjectWidget {
  const _ReportHeight({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportHeight(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderReportHeight renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderReportHeight extends RenderProxyBox {
  _RenderReportHeight(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == _last) return;
    final h = _last = size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(h));
  }
}

class _FormPopScope extends StatelessWidget {
  const _FormPopScope({
    required this.onHandlePop,
    required this.onClearSelection,
    required this.child,
  });

  final VoidCallback onHandlePop;
  final VoidCallback onClearSelection;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
      selector: (state) => state.readOnly || !state.isDirty,
      builder: (context, canPop) => PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) {
            onClearSelection();
          } else {
            onHandlePop();
          }
        },
        child: child,
      ),
    );
  }
}
