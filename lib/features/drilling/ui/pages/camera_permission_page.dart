import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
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

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: permanentlyDenied,
        title: Text(l10n.camera),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Icon(
                Icons.camera_alt_outlined,
                size: 64,
                color: tokens.primary,
              ),
              const SizedBox(height: 24),
              Text(
                permanentlyDenied ? l10n.cameraBlocked : l10n.cameraRationale,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: tokens.textPrimary),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: permanentlyDenied
                    ? () => _onOpenSettings(context)
                    : () => _onContinue(context),
                child: Text(
                  permanentlyDenied ? l10n.openSettings : l10n.continueLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
