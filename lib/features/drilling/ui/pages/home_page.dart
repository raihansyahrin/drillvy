import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/services/image_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/header_fade_background.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/repositories/drilling_repository.dart';
import '../cubit/activity_list_cubit.dart';
import '../cubit/activity_list_state.dart';
import '../cubit/activity_workspace_cubit.dart';
import '../widgets/activity_list_widget.dart';
import '../widgets/offline_notice_widget.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.initialTab});

  final int? initialTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  late final ActivityListCubit _draftCubit;
  late final ActivityListCubit _submittedCubit;
  ActivityWorkspaceCubit? _workspaceCubit;

  @override
  void initState() {
    super.initState();
    _workspaceCubit = _maybeReadWorkspace(context);
    if (widget.initialTab != null) {
      _workspaceCubit?.setTab(widget.initialTab!);
    }
    final repo = context.read<DrillingRepository>();
    final images = context.read<ImageService>();
    _draftCubit = ActivityListCubit(repo, images, RecordStatus.draft)..start();
    _submittedCubit = ActivityListCubit(repo, images, RecordStatus.submitted)
      ..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tabController == null) {
      final initialIndex =
          widget.initialTab ?? _workspaceCubit?.state.tabIndex ?? 0;
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      _tabController = TabController(
        length: 2,
        vsync: this,
        initialIndex: initialIndex,
        animationDuration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
      )..addListener(_onTabChanged);
    }
  }

  ActivityWorkspaceCubit? _maybeReadWorkspace(BuildContext context) {
    try {
      return context.read<ActivityWorkspaceCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _onTabChanged() {
    final controller = _tabController;
    if (controller != null && !controller.indexIsChanging) {
      _workspaceCubit?.setTab(controller.index);
    }
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTab = widget.initialTab;
    final controller = _tabController;
    if (nextTab != null &&
        oldWidget.initialTab != nextTab &&
        controller != null &&
        controller.index != nextTab) {
      controller.index = nextTab;
      _workspaceCubit?.setTab(nextTab);
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_onTabChanged);
    _tabController?.dispose();
    unawaited(_draftCubit.close());
    unawaited(_submittedCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final tokens =
        Theme.of(context).extension<AppTokens>() ??
        (isDark ? AppTokens.dark : AppTokens.light);
    final tabController = _tabController!;
    final tabHeight = math.max(
      44.0,
      MediaQuery.textScalerOf(context).scale(16) + 20,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(brightness),
      child: Scaffold(
        extendBody: true,
        body: HeaderFadeBackground(
          child: SafeArea(
            top: true,
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.space20,
                    AppTokens.space12,
                    AppTokens.space8,
                    AppTokens.space4,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            l10n.activitiesTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                              color: tokens.textPrimary,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.space8),
                      ListenableBuilder(
                        listenable: tabController,
                        builder: (context, _) => tabController.index == 0
                            ? const OfflineNoticeWidget()
                            : const SizedBox.square(dimension: 56),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space20,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: tokens.hairline, width: 1),
                      ),
                    ),
                    child: TabBar(
                      controller: tabController,
                      isScrollable: false,
                      dividerColor: Colors.transparent,
                      dividerHeight: 0,
                      indicatorSize: TabBarIndicatorSize.label,
                      splashFactory: NoSplash.splashFactory,
                      overlayColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      labelColor: tokens.textPrimary,
                      unselectedLabelColor: tokens.textSecondary,
                      labelStyle: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      indicator: UnderlineTabIndicator(
                        borderSide: BorderSide(width: 3, color: tokens.primary),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      tabs: [
                        BlocSelector<
                          ActivityListCubit,
                          ActivityListState,
                          ({bool isLoading, int count})
                        >(
                          bloc: _draftCubit,
                          selector: (state) => (
                            isLoading:
                                state.status == ActivityListStatus.initial ||
                                state.status == ActivityListStatus.loading,
                            count: state.items.length,
                          ),
                          builder: (context, tabState) => _CountTab(
                            height: tabHeight,
                            label: l10n.tabOffline,
                            isLoading: tabState.isLoading,
                            count: tabState.count,
                            tokens: tokens,
                          ),
                        ),
                        BlocSelector<
                          ActivityListCubit,
                          ActivityListState,
                          ({bool isLoading, int count})
                        >(
                          bloc: _submittedCubit,
                          selector: (state) => (
                            isLoading:
                                state.status == ActivityListStatus.initial ||
                                state.status == ActivityListStatus.loading,
                            count: state.items.length,
                          ),
                          builder: (context, tabState) => _CountTab(
                            height: tabHeight,
                            label: l10n.tabOnline,
                            isLoading: tabState.isLoading,
                            count: tabState.count,
                            tokens: tokens,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: tabController,
                    children: [
                      BlocProvider<ActivityListCubit>.value(
                        value: _draftCubit,
                        child: const ActivityListWidget(
                          status: RecordStatus.draft,
                        ),
                      ),
                      BlocProvider<ActivityListCubit>.value(
                        value: _submittedCubit,
                        child: const ActivityListWidget(
                          status: RecordStatus.submitted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: Semantics(
          label: l10n.newActivity,
          button: true,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.fabShadow,
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: SizedBox.square(
              dimension: 60,
              child: FloatingActionButton(
                shape: const CircleBorder(),
                elevation: 0,
                highlightElevation: 0,
                backgroundColor: tokens.primary,
                foregroundColor: tokens.onPrimary,
                onPressed: () {
                  if (context.windowSize == WindowSize.expanded) {
                    context.go('/activity/new');
                  } else {
                    unawaited(context.push('/activity/new'));
                  }
                },
                tooltip: l10n.newActivity,
                child: const AppIcon(AppIcons.plus, size: AppTokens.icon28),
              ),
            ),
          ),
        ),
        bottomNavigationBar: const AppNavBar(current: AppNavDestination.home),
      ),
    );
  }
}

class _CountTab extends StatelessWidget {
  const _CountTab({
    required this.height,
    required this.label,
    required this.isLoading,
    required this.count,
    required this.tokens,
  });

  final double height;
  final String label;
  final bool isLoading;
  final int count;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Tab(
      height: height,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label),
              const SizedBox(width: AppTokens.space8),
              if (isLoading)
                const AppSkeletonPill()
              else
                Text(
                  '$count',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
