import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../settings/data/sample_data_seeder.dart';
import '../../data/models/drilling_activity_model.dart';
import '../cubit/activity_list_cubit.dart';
import '../cubit/activity_list_state.dart';
import 'activity_card_widget.dart';
import 'empty_state_widget.dart';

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

  Future<void> _onDelete(
    BuildContext context,
    DrillingActivityModel item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: l10n.deleteDraftConfirmTitle(item.holeId),
        message: l10n.deleteDraftConfirmBody,
        actions: [
          AppButton(
            label: l10n.deleteAction,
            variant: AppButtonVariant.destructive,
            fullWidth: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
          AppButton(
            label: l10n.cancelAction,
            variant: AppButtonVariant.text,
            fullWidth: true,
            autofocus: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final cubit = context.read<ActivityListCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final tokens = context.tokens;
    final view = View.of(context);
    final direction = Directionality.of(context);
    await cubit.delete(item);
    AppSnackbar.showWithMessenger(
      messenger,
      tokens: tokens,
      message: l10n.deleted,
      actionLabel: l10n.undo,
      onAction: () => unawaited(cubit.undoDelete()),
    );
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        '${l10n.deleted}. ${l10n.undo}',
        direction,
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
                child: AppSkeleton(width: 140, height: 12, borderRadius: 6),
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
          actionLabel: widget.status == RecordStatus.draft
              ? l10n.loadSamples
              : null,
          onAction: widget.status == RecordStatus.draft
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
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.space20,
                    AppTokens.space16,
                    AppTokens.space20,
                    0,
                  ),
                  child: Text(
                    widget.status == RecordStatus.draft
                        ? l10n.listCaptionDraft(state.items.length)
                        : l10n.listCaptionSubmitted(state.items.length),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      color: context.tokens.textSecondary,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.only(
                  top: AppTokens.space12,
                  bottom: AppNavBar.bottomClearance(context),
                ),
                sliver: state.items.length >= 200
                    ? SliverPrototypeExtentList.builder(
                        prototypeItem: ActivityCardWidget(
                          activity: state.items.first,
                          onTap: () {},
                          onDelete: widget.status == RecordStatus.draft
                              ? () {}
                              : null,
                        ),
                        itemCount: state.items.length,
                        itemBuilder: (context, index) =>
                            _buildCard(context, state.items[index]),
                      )
                    : SliverList.builder(
                        itemCount: state.items.length,
                        itemBuilder: (context, index) =>
                            _buildCard(context, state.items[index]),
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
      onDelete: widget.status == RecordStatus.draft
          ? () => unawaited(_onDelete(context, item))
          : null,
    );
  }
}
