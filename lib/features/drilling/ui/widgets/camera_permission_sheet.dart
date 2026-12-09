import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_bottom_sheet.dart';
import 'package:drillvy/core/widgets/app_button.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

/// Opens the camera permission sheet. Returns the permission status after
/// the user taps Continue, or null when the user dismisses the sheet.
Future<PermissionStatus?> showCameraPermissionSheet(
  BuildContext context, {
  required bool permanentlyDenied,
}) {
  return showAppSheet<PermissionStatus>(
    context: context,
    builder: (_) => CameraPermissionSheet(permanentlyDenied: permanentlyDenied),
  );
}

class CameraPermissionSheet extends StatelessWidget {
  const CameraPermissionSheet({super.key, required this.permanentlyDenied});

  final bool permanentlyDenied;

  Future<void> _onContinue(BuildContext context) async {
    final status = await context.read<ImageService>().requestCamera();
    if (context.mounted) {
      Navigator.of(context).pop<PermissionStatus>(status);
    }
  }

  Future<void> _onOpenSettings(BuildContext context) async {
    await context.read<ImageService>().openSettings();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;

    return AppBottomSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.camera,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space24),
          Center(
            child: AppIcon(
              AppIcons.camera,
              size: AppTokens.icon48,
              color: tokens.primary,
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          Text(
            permanentlyDenied ? l10n.cameraBlocked : l10n.cameraRationale,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: tokens.textPrimary),
          ),
          const SizedBox(height: AppTokens.space24),
          AppButton(
            fullWidth: true,
            label: permanentlyDenied ? l10n.openSettings : l10n.continueLabel,
            onPressed: permanentlyDenied
                ? () => _onOpenSettings(context)
                : () => _onContinue(context),
          ),
          if (permanentlyDenied) ...[
            const SizedBox(height: AppTokens.space8),
            AppButton(
              fullWidth: true,
              variant: AppButtonVariant.text,
              label: l10n.closeAction,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ],
      ),
    );
  }
}
