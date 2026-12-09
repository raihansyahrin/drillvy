import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/services/image_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/repositories/drilling_repository.dart';
import '../cubit/activity_list_cubit.dart';
import '../cubit/activity_workspace_cubit.dart';
import '../widgets/activity_list_widget.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.initialTab});

  final int? initialTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final ActivityListCubit _draftCubit;
  late final ActivityListCubit _submittedCubit;
  ActivityWorkspaceCubit? _workspaceCubit;

  @override
  void initState() {
    super.initState();
    _workspaceCubit = _maybeReadWorkspace(context);
    final initialIndex =
        widget.initialTab ?? _workspaceCubit?.state.tabIndex ?? 0;
    if (widget.initialTab != null) {
      _workspaceCubit?.setTab(widget.initialTab!);
    }
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: initialIndex,
    );
    _tabController.addListener(_onTabChanged);
    final repo = context.read<DrillingRepository>();
    final images = context.read<ImageService>();
    _draftCubit = ActivityListCubit(repo, images, RecordStatus.draft)..start();
    _submittedCubit = ActivityListCubit(repo, images, RecordStatus.submitted)
      ..start();
  }

  ActivityWorkspaceCubit? _maybeReadWorkspace(BuildContext context) {
    try {
      return context.read<ActivityWorkspaceCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      _workspaceCubit?.setTab(_tabController.index);
    }
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTab = widget.initialTab;
    if (nextTab != null &&
        oldWidget.initialTab != nextTab &&
        _tabController.index != nextTab) {
      _tabController.index = nextTab;
      _workspaceCubit?.setTab(nextTab);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    unawaited(_draftCubit.close());
    unawaited(_submittedCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tokens =
        Theme.of(context).extension<AppTokens>() ??
        (isDark ? AppTokens.dark : AppTokens.light);
    final trackColor = isDark
        ? AppColors.darkSegmentedTrack
        : AppColors.lightSegmentedTrack;
    final tabHeight = math.max(
      36.0,
      MediaQuery.textScalerOf(context).scale(15) + 14,
    );
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(l10n.appTitle),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(tabHeight + 18),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: TabBar(
                  controller: _tabController,
                  dividerColor: Colors.transparent,
                  dividerHeight: 0,
                  indicatorSize: TabBarIndicatorSize.tab,
                  splashFactory: NoSplash.splashFactory,
                  overlayColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  labelColor: tokens.textPrimary,
                  unselectedLabelColor: tokens.textSecondary,
                  labelStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  indicator: BoxDecoration(
                    color: tokens.surfaceRaised,
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: const [
                      BoxShadow(
                        offset: Offset(0, 1),
                        blurRadius: 3,
                        color: AppColors.segmentedThumbShadow,
                      ),
                    ],
                  ),
                  tabs: [
                    Tab(height: tabHeight, text: l10n.tabOffline),
                    Tab(height: tabHeight, text: l10n.tabOnline),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          BlocProvider<ActivityListCubit>.value(
            value: _draftCubit,
            child: const ActivityListWidget(status: RecordStatus.draft),
          ),
          BlocProvider<ActivityListCubit>.value(
            value: _submittedCubit,
            child: const ActivityListWidget(status: RecordStatus.submitted),
          ),
        ],
      ),
      floatingActionButton: Semantics(
        label: l10n.newActivity,
        button: true,
        child: FloatingActionButton(
          shape: const CircleBorder(),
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
          child: const Icon(Icons.add),
        ),
      ),
      bottomNavigationBar: const AppNavBar(current: AppNavDestination.home),
    );
  }
}
