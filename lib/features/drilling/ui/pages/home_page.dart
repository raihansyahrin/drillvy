import 'package:drillvy/injection_container.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/header_fade_background.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/drilling_activity_model.dart';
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
  TabController? _tabController;
  late final ActivityListCubit _draftCubit;
  late final ActivityListCubit _submittedCubit;
  ActivityWorkspaceCubit? _workspaceCubit;
  // List or grid, shared by both tabs and saved in SettingsService.
  bool _gridView = false;
  // Search field in the title row. One query for both tabs.
  bool _searching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _workspaceCubit = _maybeReadWorkspace(context);
    if (widget.initialTab != null) {
      _workspaceCubit?.setTab(widget.initialTab!);
    }
    _draftCubit = context.read<DraftListCubit>();
    _submittedCubit = context.read<SubmittedListCubit>();
    unawaited(_loadGridLayout());
  }

  SettingsService? _maybeReadSettings() {
    return sl.isRegistered<SettingsService>() ? sl<SettingsService>() : null;
  }

  Future<void> _loadGridLayout() async {
    final grid = await _maybeReadSettings()?.gridLayout() ?? false;
    if (mounted && grid != _gridView) setState(() => _gridView = grid);
  }

  void _setQuery(String query, AppLocalizations l10n) {
    final needle = query.trim().toLowerCase();
    final statuses = <WorkStatus>{
      if (needle.isNotEmpty) ...[
        if (l10n.statusComplete.toLowerCase().contains(needle))
          WorkStatus.complete,
        if (l10n.statusNotComplete.toLowerCase().contains(needle))
          WorkStatus.notComplete,
      ],
    };
    String dateText(DateTime d) => AppDateFormat.date(d, l10n.localeName);
    _draftCubit.setQuery(query, statuses: statuses, dateText: dateText);
    _submittedCubit.setQuery(query, statuses: statuses, dateText: dateText);
  }

  void _closeSearch() {
    _searchController.clear();
    _draftCubit.setQuery('');
    _submittedCubit.setQuery('');
    setState(() => _searching = false);
  }

  void _toggleGridView() {
    setState(() => _gridView = !_gridView);
    unawaited(_maybeReadSettings()?.setGridLayout(_gridView));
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

  /// True while the list scrolls down: the title row and the nav bar slide
  /// away. They return on any scroll up, at the top, or on a tab change.
  final ValueNotifier<bool> _chromeHidden = ValueNotifier(false);

  // Hide only when the list is longer than the screen by more than the space
  // the hidden parts give back. Else the list would jump back and forth.
  static const double _hideMinExtent = 240;

  bool _onScroll(ScrollNotification n) {
    // The tab pager is a horizontal scrollable above the lists: skip it.
    if (n.metrics.axis != Axis.vertical) return false;
    final m = n.metrics;
    if (n is UserScrollNotification) {
      if (n.direction == ScrollDirection.reverse &&
          m.maxScrollExtent > _hideMinExtent) {
        _chromeHidden.value = true;
      } else if (n.direction == ScrollDirection.forward) {
        _chromeHidden.value = false;
      }
    } else if (n is ScrollEndNotification && m.pixels <= 0) {
      _chromeHidden.value = false;
    }
    return false;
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
    _chromeHidden.value = false;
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
    _chromeHidden.dispose();
    _searchController.dispose();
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
        body: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: HeaderFadeBackground(
            child: SafeArea(
              top: true,
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Collapsible(
                    hidden: _chromeHidden,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // The 48 dp search button sets the row height, so the
                        // top padding is 8 dp less than the title alone needs.
                        // Right padding 16 + 4 dp clear hit area puts the
                        // visible box on the same 20 dp edge as the tabs.
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppTokens.space20,
                            AppTokens.space4,
                            AppTokens.space16,
                            0,
                          ),
                          child: SizedBox(
                            height: 48,
                            child: Row(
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
                                if (!_searching)
                                  HeaderIconButton(
                                    icon: AppIcons.search,
                                    label: l10n.searchButtonLabel,
                                    onTap: () =>
                                        setState(() => _searching = true),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Outside _Collapsible: the search field stays when the
                  // title row slides away on scroll.
                  if (_searching)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTokens.space20,
                        AppTokens.space8,
                        AppTokens.space20,
                        AppTokens.space12,
                      ),
                      child: _SearchField(
                        controller: _searchController,
                        hint: l10n.searchHint,
                        closeLabel: l10n.searchCloseLabel,
                        onChanged: (q) => _setQuery(q, l10n),
                        onClose: _closeSearch,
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
                          borderSide: BorderSide(
                            width: 3,
                            color: tokens.primary,
                          ),
                          // Radius 2-3 dp: tiny bar/indicator corner, no token.
                          borderRadius: BorderRadius.circular(2),
                        ),
                        tabs: [
                          _LabelTab(height: tabHeight, label: l10n.tabOffline),
                          _LabelTab(height: tabHeight, label: l10n.tabOnline),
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
                          child: ActivityListWidget(
                            status: RecordStatus.draft,
                            gridView: _gridView,
                            onToggleLayout: _toggleGridView,
                          ),
                        ),
                        BlocProvider<ActivityListCubit>.value(
                          value: _submittedCubit,
                          child: ActivityListWidget(
                            status: RecordStatus.submitted,
                            gridView: _gridView,
                            onToggleLayout: _toggleGridView,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        floatingActionButton: Semantics(
          label: l10n.newActivity,
          button: true,
          child: SizedBox.square(
            dimension: 60,
            child: FloatingActionButton(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radius20),
              ),
              elevation: 0,
              highlightElevation: 0,
              backgroundColor: tokens.primary,
              foregroundColor: tokens.onPrimary,
              onPressed: () {
                if (context.useTwoPane) {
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
        bottomNavigationBar: _Collapsible(
          hidden: _chromeHidden,
          child: const AppNavBar(current: AppNavDestination.home),
        ),
      ),
    );
  }
}

class _LabelTab extends StatelessWidget {
  const _LabelTab({required this.height, required this.label});

  final double height;
  final String label;

  @override
  Widget build(BuildContext context) => Tab(
    height: height,
    child: Center(
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    ),
  );
}

/// Slides its child away (height to zero) while [hidden] is true.
class _Collapsible extends StatelessWidget {
  const _Collapsible({required this.hidden, required this.child});

  final ValueNotifier<bool> hidden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder<bool>(
      valueListenable: hidden,
      child: child,
      builder: (context, isHidden, child) => ExcludeSemantics(
        excluding: isHidden,
        child: IgnorePointer(
          ignoring: isHidden,
          child: ClipRect(
            child: AnimatedAlign(
              alignment: Alignment.topCenter,
              heightFactor: isHidden ? 0 : 1,
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Search field under the title. Takes focus when shown. The X inside it
/// clears the text and closes the search.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.closeLabel,
    required this.onChanged,
    required this.onClose,
  });

  final TextEditingController controller;
  final String hint;
  final String closeLabel;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radius12),
      borderSide: BorderSide(color: color, width: width),
    );
    return TextField(
      controller: controller,
      autofocus: true,
      onChanged: onChanged,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      textInputAction: TextInputAction.search,
      style: TextStyle(fontSize: 16, color: tokens.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 1,
        hintStyle: TextStyle(
          fontSize: 16,
          color: tokens.textSecondary,
          overflow: TextOverflow.ellipsis,
        ),
        filled: true,
        fillColor: tokens.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
        prefixIcon: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
          child: AppIcon(
            AppIcons.search,
            size: AppTokens.icon20,
            color: tokens.textSecondary,
          ),
        ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: Semantics(
          button: true,
          label: closeLabel,
          child: InkResponse(
            onTap: onClose,
            radius: AppTokens.radius24,
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: AppIcon(
                  AppIcons.xmark,
                  size: AppTokens.icon20,
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ),
        ),
        suffixIconConstraints: const BoxConstraints(),
        border: border(tokens.hairline, 1),
        enabledBorder: border(tokens.hairline, 1),
        focusedBorder: border(tokens.primary, 1.5),
      ),
    );
  }
}
