import 'package:drillvy/core/layout/open_route.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/widgets/read_only_detail_body.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Top bar of the form: close or back button, title, and the detail actions
/// (edit, delete, submitted info).
class FormAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FormAppBar({
    required this.id,
    required this.showLeadingClose,
    required this.onClose,
    required this.onDelete,
    super.key,
  });

  /// Draft id from the route; null for a new activity.
  final int? id;

  /// Compact screens show a leading button. Expanded screens do not.
  final bool showLeadingClose;
  final VoidCallback onClose;
  final void Function(String holeId) onDelete;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      automaticallyImplyLeading: false,
      centerTitle: false,
      titleSpacing: 0,
      leadingWidth: showLeadingClose ? 56 : null,
      leading: showLeadingClose ? _leading() : null,
      title: _title(context),
      actions: [_detailActions(), _infoAction()],
    );
  }

  Widget _leading() {
    return BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
      selector: (state) => state.readOnly,
      builder: (context, readOnly) {
        final tokens = context.tokens;
        final isCreate = id == null && !readOnly;
        final icon = AppIcon(
          isCreate ? AppIcons.xmark : AppIcons.navArrowLeft,
          size: AppTokens.icon24,
          color: tokens.textPrimary,
        );
        final tooltip = isCreate
            ? MaterialLocalizations.of(context).closeButtonTooltip
            : MaterialLocalizations.of(context).backButtonTooltip;
        // The read-only detail uses the kit icon button; the form keeps IconButton.
        if (readOnly) {
          return AppIconButton(
            icon: icon,
            tooltip: tooltip,
            onPressed: onClose,
          );
        }
        return IconButton(
          style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
          icon: icon,
          tooltip: tooltip,
          onPressed: onClose,
        );
      },
    );
  }

  Widget _title(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.only(
        left: showLeadingClose ? AppTokens.space4 : AppTokens.space20,
        right: AppTokens.space16,
      ),
      child: BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
        selector: (state) => state.readOnly,
        builder: (context, readOnly) => Text(
          readOnly
              ? l10n.recordDetailTitle
              : (id == null ? l10n.newActivity : l10n.editDraftTitle),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: tokens.textPrimary,
          ),
        ),
      ),
    );
  }

  /// Edit and delete buttons, shown for a saved draft in read-only mode.
  Widget _detailActions() {
    return BlocSelector<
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
        final l10n = AppLocalizations.of(context);
        final tokens = context.tokens;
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
                onPressed: () => context.openRoute('/activity/${bar.id}/edit'),
              ),
              AppIconButton(
                tooltip: l10n.deleteAction,
                icon: AppIcon(
                  AppIcons.trash,
                  size: AppTokens.icon24,
                  color: tokens.destructive,
                ),
                boxColor: tokens.fieldFill,
                onPressed: () => onDelete(bar.holeId),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Info button, shown once the draft was submitted.
  Widget _infoAction() {
    return BlocSelector<ActivityFormCubit, ActivityFormState, DateTime?>(
      selector: (state) => state.readOnly ? state.submittedAt : null,
      builder: (context, submittedAt) {
        if (submittedAt == null) return const SizedBox.shrink();
        final l10n = AppLocalizations.of(context);
        final tokens = context.tokens;
        return Padding(
          padding: const EdgeInsets.only(right: AppTokens.space12),
          child: AppIconButton(
            tooltip: l10n.infoButtonLabel,
            icon: AppIcon(
              AppIcons.infoCircle,
              size: AppTokens.icon24,
              color: tokens.textPrimary,
            ),
            boxColor: tokens.fieldFill,
            onPressed: () => showSubmittedInfoSheet(context, submittedAt),
          ),
        );
      },
    );
  }
}
