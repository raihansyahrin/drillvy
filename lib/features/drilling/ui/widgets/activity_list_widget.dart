import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_nav_bar.dart';
import '../../../../core/constants/app_limits.dart';
import '../../../../core/layout/window_size_helper.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../settings/data/sample_data_seeder.dart';
import '../../data/models/drilling_activity_model.dart';
import '../cubit/activity_list_cubit.dart';
import '../cubit/activity_list_state.dart';
import 'activity_card_widget.dart';
import 'empty_state_widget.dart';
import 'offline_notice_widget.dart';

class ActivityListWidget extends StatelessWidget {
  const ActivityListWidget({required this.status, super.key});

  final RecordStatus status;

  Future<void> _onDelete(
    BuildContext context,
    DrillingActivityModel item,
  ) async {
    final cubit = context.read<ActivityListCubit>();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    await cubit.delete(item);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: AppLimits.undoDuration,
          content: Text(l10n.deleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => unawaited(cubit.undoDelete()),
          ),
        ),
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
    return BlocBuilder<ActivityListCubit, ActivityListState>(
      builder: (context, state) => switch (state.status) {
        ActivityListStatus.initial || ActivityListStatus.loading =>
          const Center(child: CircularProgressIndicator()),
        ActivityListStatus.empty => EmptyStateWidget(
          message: status == RecordStatus.draft
              ? l10n.emptyOffline
              : l10n.emptyOnline,
          actionLabel: status == RecordStatus.draft ? l10n.loadSamples : null,
          onAction: status == RecordStatus.draft
              ? () => unawaited(_onLoadSamples(context))
              : null,
        ),
        ActivityListStatus.error => EmptyStateWidget(
          icon: Icons.error_outline,
          message: l10n.errorGeneric,
          actionLabel: l10n.retry,
          onAction: () => context.read<ActivityListCubit>().start(),
        ),
        ActivityListStatus.loaded => Column(
          children: [
            if (status == RecordStatus.draft)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: OfflineNoticeWidget(),
              ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.only(
                  bottom: AppNavBar.bottomClearance(context),
                ),
                itemCount: state.items.length,
                prototypeItem: ActivityCardWidget(
                  activity: state.items.first, onTap: () {},
                  onDelete: status == RecordStatus.draft ? () {} : null,
                ),
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  return ActivityCardWidget(
                    activity: item,
                    onTap: () {
                      final route = '/activity/${item.id}';
                      if (context.windowSize == WindowSize.expanded) {
                        context.go(route);
                      } else {
                        unawaited(context.push(route));
                      }
                    },
                    onDelete: status == RecordStatus.draft
                        ? () => unawaited(_onDelete(context, item))
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      },
    );
  }
}
