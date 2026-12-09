import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../settings/data/sample_data_seeder.dart';
import '../../data/models/drilling_activity_model.dart';
import '../cubit/activity_list_cubit.dart';
import '../cubit/activity_list_state.dart';
import 'activity_card_widget.dart';
import 'activity_filter_sheet.dart';
import 'empty_state_widget.dart';
import 'offline_notice_widget.dart';

class ActivityListWidget extends StatefulWidget {
  const ActivityListWidget({required this.status, super.key});

  final RecordStatus status;

  @override
  State<ActivityListWidget> createState() => _ActivityListWidgetState();
}

class _ActivityListWidgetState extends State<ActivityListWidget> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onLoadSamples(BuildContext context) async {
    SampleDataSeeder? seeder;
    try {
      seeder = context.read<SampleDataSeeder>();
    } catch (_) {
      seeder = null;
    }
    if (seeder != null) {
      await seeder.seed();
    } else if (context.mounted) {
      await context.push('/settings');
    }
  }

  // Tests and previews without an AppEnv provider behave like dev.
  bool _allowSamples(BuildContext context) {
    try {
      return context.read<AppEnv>().allowSampleData;
    } catch (_) {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showSamples =
        widget.status == RecordStatus.draft && _allowSamples(context);
    final inNestedScroll =
        context.findAncestorWidgetOfExactType<NestedScrollView>() != null;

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
        ActivityListStatus.loaded => Scrollbar(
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
                  handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                    context,
                  ),
                ),
              SliverToBoxAdapter(
                child: _ListHeader(
                  submitted: widget.status == RecordStatus.submitted,
                  caption:
                      '${state.items.length} ${widget.status == RecordStatus.draft ? l10n.listCaptionDraft : l10n.listCaptionSubmitted}',
                  filter: state.filter,
                ),
              ),
              if (state.visible.isEmpty)
                SliverToBoxAdapter(
                  child: _NoResults(
                    message: l10n.filterNoResults,
                    actionLabel: l10n.filterResetAction,
                    onAction: () => context.read<ActivityListCubit>().setFilter(
                      ActivityListFilter.none,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.only(
                    top: AppTokens.space12,
                    bottom: AppNavBar.bottomClearance(context),
                  ),
                  sliver: state.visible.length >= 200
                      ? SliverPrototypeExtentList.builder(
                          prototypeItem: ActivityCardWidget(
                            activity: state.visible.first,
                            onTap: () {},
                          ),
                          itemCount: state.visible.length,
                          itemBuilder: (context, index) =>
                              _buildCard(context, state.visible[index]),
                        )
                      : SliverList.builder(
                          itemCount: state.visible.length,
                          itemBuilder: (context, index) =>
                              _buildCard(context, state.visible[index]),
                        ),
                ),
            ],
          ),
        ),
      },
    );
  }

  Widget _buildCard(BuildContext context, DrillingActivityModel item) {
    return ActivityCardWidget(
      key: ValueKey(item.id),
      activity: item,
      onTap: () {
        final route = '/activity/${item.id}';
        if (context.windowSize == WindowSize.expanded) {
          context.go(route);
        } else {
          unawaited(context.push(route));
        }
      },
    );
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({
    required this.submitted,
    required this.caption,
    required this.filter,
  });

  final bool submitted;
  final String caption;
  final ActivityListFilter filter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space8,
        AppTokens.space8,
        AppTokens.space8,
        0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: OfflineNoticeWidget(submitted: submitted, caption: caption),
          ),
          Semantics(
            button: true,
            label: l10n.filterButtonLabel,
            child: InkResponse(
              radius: AppTokens.radius28,
              onTap: () async {
                final cubit = context.read<ActivityListCubit>();
                final next = await showActivityFilterSheet(context, filter);
                if (next != null) cubit.setFilter(next);
              },
              child: SizedBox.square(
                dimension: 56,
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
                          borderRadius: BorderRadius.circular(
                            AppTokens.radius12,
                          ),
                        ),
                        child: AppIcon(
                          AppIcons.filterList,
                          size: AppTokens.icon20,
                          color: tokens.textPrimary,
                        ),
                      ),
                      if (filter.isActive)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tokens.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: tokens.surface,
                                width: 2,
                              ),
                            ),
                            child: const SizedBox.square(dimension: 10),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(AppTokens.space24),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: tokens.textSecondary),
          ),
          const SizedBox(height: AppTokens.space16),
          AppButton(
            label: actionLabel,
            variant: AppButtonVariant.outline,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}
