import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/camera_permission_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// Picks a photo for the form. The camera first needs permission, and a
/// blocked camera opens the permission page.
Future<void> pickFormPhoto(
  BuildContext context,
  ActivityFormCubit cubit,
  ImageSource source,
  int? draftId,
) async {
  if (source == ImageSource.camera) {
    final images = context.read<ImageService>();
    var status = await images.cameraStatus();
    if (!context.mounted) return;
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
      if (context.mounted && !wasBlocked && status.isPermanentlyDenied) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const CameraPermissionPage(permanentlyDenied: true),
          ),
        );
        return;
      }
      if (!context.mounted || (!status.isGranted && !status.isLimited)) return;
    }
    _setPendingPhotoTarget(context, draftId);
  }
  await cubit.pickPhoto(source);
}

void _setPendingPhotoTarget(BuildContext context, int? draftId) {
  try {
    final settings = context.read<SettingsService>();
    unawaited(settings.setPendingPhotoTarget(draftId));
  } catch (_) {
    // Optional in isolated widget tests without SettingsService.
  }
}
