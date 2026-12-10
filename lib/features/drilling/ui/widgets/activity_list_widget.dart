import 'package:drillvy/injection_container.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/config/app_info.dart';
import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../settings/data/sample_data_seeder.dart';
import '../../data/models/drilling_activity_model.dart';
import '../cubit/activity_list_cubit.dart';
import '../cubit/activity_list_state.dart';
import '../helper/date_groups.dart';
import 'activity_card_widget.dart';
import 'activity_date_header.dart';
import 'activity_filter_sheet.dart';
import 'activity_grid_card_widget.dart';
import 'empty_state_widget.dart';
import 'offline_notice_widget.dart';

class ActivityListWidget extends StatefulWidget {
  const ActivityListWidget({
    required this.status,
    required this.gridView,
    required this.onToggleLayout,
    super.key,
  });

  final RecordStatus status;

  /// Two-column grid instead of the list. The owner (HomePage) keeps it
  /// shared by both tabs and saved.
  final bool gridView;
  final VoidCallback onToggleLayout;

  @override
  State<ActivityListWidget> createState() => _ActivityListWidgetState();
}

class _ActivityListWidgetState extends State<ActivityListWidget> {
  final ScrollController _scrollController = ScrollController();

  // FAB placement: it stays at bottom-right, above the pill row (Scaffold
  // endFloat), so it never sits in the nav row. In wide layouts the list
  // keeps this right padding so cards do not run under the FAB (60 dp + 16
  // dp margin + gap). Bottom padding already clears the pill.
  static const double _wideRightReserve = 96;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onLoadSamples(BuildContext context) async {
    if (sl.isRegistered<SampleDataSeeder>()) {
      await sl<SampleDataSeeder>().seed();
    } else if (context.mounted) {
      await context.push('/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showSamples =
        widget.status == RecordStatus.draft && AppInfo.showSampleData;
    final inNestedScroll =
        context.findAncestorWidgetOfExactType<NestedScrollView>() != null;

    // Wide = this list's own width (a pane in two-pane tablet layouts).
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > AppNavBar.wideWidth;
        final rightReserve = wide ? _wideRightReserve : 0.0;
        return BlocBuilder<ActivityListCubit, ActivityListState>(
          builder: (context, state) => switch (state.status) {
            ActivityListStatus.initial || ActivityListStatus.loading => Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppTokens.space20,
                    AppTokens.space16,
                    AppTokens.space20,
                    0,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppSkeleton(
                      width: 140,
                      height: 12,
                      borderRadius: AppTokens.radius8,
                    ),
                  ),
                ),
                Expanded(
                  child: AppSkeletonList(
                    bottomPadding: AppNavBar.bottomClearance(context),
                  ),
                ),
              ],
            ),
            ActivityListStatus.empty => EmptyStateWidget(
              message: widget.status == RecordStatus.draft
                  ? l10n.emptyOffline
                  : l10n.emptyOnline,
              actionLabel: showSamples ? l10n.loadSamples : null,
              onAction: showSamples
                  ? () => unawaited(_onLoadSamples(context))
                  : null,
            ),
            ActivityListStatus.error => EmptyStateWidget(
              icon: AppIcons.warningCircle,
              message: l10n.errorGeneric,
              actionLabel: l10n.retry,
              onAction: () => context.read<ActivityListCubit>().start(),
            ),
            ActivityListStatus.loaded => Column(
              children: [
                // Outside the scroll view: the header stays fixed while the
                // list scrolls, and the sticky date headers pin under it.
                _ListHeader(
                  submitted: widget.status == RecordStatus.submitted,
                  caption:
                      '${state.items.length} ${widget.status == RecordStatus.draft ? l10n.listCaptionDraft : l10n.listCaptionSubmitted}',
                  filter: state.filter,
                  gridView: widget.gridView,
                  onToggleLayout: widget.onToggleLayout,
                ),
                Expanded(
                  child: Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: true,
                    thickness: 4,
                    // Radius 2-3 dp: tiny bar/indicator corner, no token.
                    radius: const Radius.circular(2),
                    child: CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        if (inNestedScroll)
                          SliverOverlapInjector(
                            handle:
                                NestedScrollView.sliverOverlapAbsorberHandleFor(
                                  context,
                                ),
                          ),
                        if (state.visible.isEmpty)
                          SliverToBoxAdapter(
                            child: _NoResults(
                              message: l10n.filterNoResults,
                              // Search is cleared with the X in its own field.
                              actionLabel: state.filter.isActive
                                  ? l10n.filterResetAction
                                  : null,
                              onAction: state.filter.isActive
                                  ? () => context
                                        .read<ActivityListCubit>()
                                        .setFilter(ActivityListFilter.none)
                                  : null,
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.only(
                              top: AppTokens.space12,
                              bottom: AppNavBar.bottomClearance(context),
                              right: rightReserve,
                            ),
                            sliver: SliverMainAxisGroup(
                              slivers: _groupedSlivers(
                                context,
                                state.visible,
                                wide: wide,
                                sort: state.filter.sort,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          },
        );
      },
    );
  }

  // Newest and oldest sorts get a pinned date header per group. Other sorts
  // keep one plain list. Grouping is O(n) per build; items stay lazy.
  List<Widget> _groupedSlivers(
    BuildContext context,
    List<DrillingActivityModel> visible, {
    required bool wide,
    required ListSort sort,
  }) {
    if (sort != ListSort.newest && sort != ListSort.oldest) {
      return [_itemsSliver(context, visible, wide: wide)];
    }
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final groups = groupByDate(
      visible,
      DateTime.now(),
      newestFirst: sort == ListSort.newest,
    );
    return [
      for (final group in groups)
        SliverMainAxisGroup(
          key: ValueKey('${group.kind.name}-${group.month}'),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: ActivityDateHeaderDelegate(
                _groupLabel(group, l10n, locale),
              ),
            ),
            _itemsSliver(context, group.items, wide: wide),
          ],
        ),
    ];
  }

  String _groupLabel(DateGroup group, AppLocalizations l10n, String locale) =>
      switch (group.kind) {
        DateGroupKind.today => l10n.groupToday,
        DateGroupKind.yesterday => l10n.groupYesterday,
        DateGroupKind.last7 => l10n.groupLast7,
        DateGroupKind.last30 => l10n.groupLast30,
        DateGroupKind.month => DateFormat.yMMMM(locale).format(group.month!),
      };

  Widget _itemsSliver(
    BuildContext context,
    List<DrillingActivityModel> items, {
    required bool wide,
  }) {
    if (widget.gridView) {
      return SliverToBoxAdapter(
        child: _buildGrid(context, items, columns: wide ? 3 : 2),
      );
    }
    if (wide) return _buildRowsSliver(context, items);
    return items.length >= 200
        ? SliverPrototypeExtentList.builder(
            prototypeItem: ActivityCardWidget(
              activity: items.first,
              onTap: () {},
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => _buildCard(context, items[index]),
          )
        : SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, index) => _buildCard(context, items[index]),
          );
  }

  void _openActivity(BuildContext context, DrillingActivityModel item) {
    final route = '/activity/${item.id}';
    if (context.useTwoPane) {
      context.go(route);
    } else {
      unawaited(context.push(route));
    }
  }

  Widget _buildCard(BuildContext context, DrillingActivityModel item) {
    return ActivityCardWidget(
      key: ValueKey(item.id),
      activity: item,
      onTap: () => _openActivity(context, item),
    );
  }

  // Wide list: two normal list cards per row, built lazily (one row per
  // SliverList item). Cards are single-line rows, so both cards in a row share
  // the same height without IntrinsicHeight (card uses LayoutBuilder).
  Widget _buildRowsSliver(
    BuildContext context,
    List<DrillingActivityModel> items,
  ) {
    return SliverList.builder(
      itemCount: (items.length + 1) ~/ 2,
      itemBuilder: (context, row) {
        final first = items[row * 2];
        final second = row * 2 + 1 < items.length ? items[row * 2 + 1] : null;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildCard(context, first)),
            Expanded(
              child: second == null
                  ? const SizedBox.shrink()
                  : _buildCard(context, second),
            ),
          ],
        );
      },
    );
  }

  // Note: grid builds every card at once (no lazy masonry sliver in
  // core Flutter, no new package). Ceiling ~200 drafts; past that, switch to
  // lazy SliverList rows like _buildRowsSliver.
  Widget _buildGrid(
    BuildContext context,
    List<DrillingActivityModel> items, {
    required int columns,
  }) {
    final cols = List.generate(columns, (_) => <Widget>[]);
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final card = Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.space12),
        child: ActivityGridCardWidget(
          key: ValueKey(item.id),
          activity: item,
          onTap: () => _openActivity(context, item),
        ),
      );
      cols[i % columns].add(card);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var c = 0; c < columns; c++) ...[
            if (c > 0) const SizedBox(width: AppTokens.space12),
            Expanded(child: Column(children: cols[c])),
          ],
        ],
      ),
    );
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({
    required this.submitted,
    required this.caption,
    required this.filter,
    required this.gridView,
    required this.onToggleLayout,
  });

  final bool submitted;
  final String caption;
  final ActivityListFilter filter;
  final bool gridView;
  final VoidCallback onToggleLayout;

  Future<void> _openFilter(BuildContext context) async {
    final cubit = context.read<ActivityListCubit>();
    final next = await showActivityFilterSheet(context, filter);
    if (next != null) cubit.setFilter(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space8,
        AppTokens.space16,
        0,
      ),
      child: Row(
        children: [
          // Expanded pushes the two buttons to the right edge; the pill stays left.
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: OfflineNoticeWidget(
                submitted: submitted,
                caption: caption,
              ),
            ),
          ),
          HeaderIconButton(
            icon: gridView ? AppIcons.tableRows : AppIcons.viewGrid,
            label: gridView ? l10n.showAsList : l10n.showAsGrid,
            onTap: onToggleLayout,
          ),
          // 4 dp here plus 4 dp of clear hit area on each button: 12 dp visible.
          const SizedBox(width: AppTokens.space4),
          HeaderIconButton(
            icon: AppIcons.filter,
            label: l10n.filterButtonLabel,
            onTap: () => unawaited(_openFilter(context)),
            showDot: filter.isActive,
          ),
        ],
      ),
    );
  }
}

/// 40 dp tinted box with a 48 dp hit area. Used by the list header buttons
/// and the Home search button.
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.showDot = false,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        radius: AppTokens.radius28,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.fieldFill,
                    borderRadius: BorderRadius.circular(AppTokens.radius12),
                  ),
                  child: AppIcon(
                    icon,
                    size: AppTokens.icon20,
                    color: tokens.textPrimary,
                  ),
                ),
                if (showDot)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: tokens.surface, width: 2),
                      ),
                      child: const SizedBox.square(dimension: 10),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(AppTokens.space24),
      child: Column(
        children: [
          // Same icon size and gap as EmptyStateWidget.
          AppIcon(
            AppIcons.search,
            size: AppTokens.icon48,
            color: tokens.textSecondary,
          ),
          const SizedBox(height: AppTokens.space16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: tokens.textSecondary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppTokens.space16),
            AppButton(
              label: actionLabel!,
              variant: AppButtonVariant.outline,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
