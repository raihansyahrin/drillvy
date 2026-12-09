import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/theme/header_fade_background.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraPermissionPage extends StatelessWidget {
  const CameraPermissionPage({super.key, required this.permanentlyDenied});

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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(Theme.of(context).brightness),
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          automaticallyImplyLeading: permanentlyDenied,
          title: Text(l10n.camera),
        ),
        body: HeaderFadeBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppTokens.space24),
                  AppIcon(
                    AppIcons.camera,
                    size: AppTokens.icon64,
                    color: tokens.primary,
                  ),
                  const SizedBox(height: AppTokens.space24),
                  Text(
                    permanentlyDenied
                        ? l10n.cameraBlocked
                        : l10n.cameraRationale,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: tokens.textPrimary),
                  ),
                  const SizedBox(height: AppTokens.space24),
                  AppButton(
                    fullWidth: true,
                    label: permanentlyDenied
                        ? l10n.openSettings
                        : l10n.continueLabel,
                    onPressed: permanentlyDenied
                        ? () => _onOpenSettings(context)
                        : () => _onContinue(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
