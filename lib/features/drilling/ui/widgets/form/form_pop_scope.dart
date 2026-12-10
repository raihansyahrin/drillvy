import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Intercepts system back while the form has unsaved changes, so the page can
/// show the discard dialog first.
class FormPopScope extends StatelessWidget {
  const FormPopScope({
    required this.onHandlePop,
    required this.onClearSelection,
    required this.child,
    super.key,
  });

  final VoidCallback onHandlePop;
  final VoidCallback onClearSelection;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ActivityFormCubit, ActivityFormState, bool>(
      selector: (state) => !state.needsDiscardConfirm,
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
