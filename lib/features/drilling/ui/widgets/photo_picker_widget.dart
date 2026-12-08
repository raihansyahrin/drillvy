import 'dart:io';

import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PhotoPickerWidget extends StatelessWidget {
  const PhotoPickerWidget({
    super.key,
    required this.photoPath,
    required this.pickingPhoto,
    required this.readOnly,
    required this.onPickSource,
    this.errorText,
  });

  final String? photoPath;
  final bool pickingPhoto;
  final bool readOnly;
  final ValueChanged<ImageSource> onPickSource;
  final String? errorText;

  Future<void> _showSourceSheet(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final selected = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(l10n.camera),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.gallery),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (selected != null) {
      onPickSource(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!readOnly)
          Semantics(
            label: l10n.takePicture,
            button: true,
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: pickingPhoto
                    ? null
                    : () => _showSourceSheet(context),
                child: pickingPhoto
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.takePicture),
              ),
            ),
          ),
        if (photoPath != null && photoPath!.isNotEmpty) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 160,
              height: 120,
              color: tokens.surfaceRaised,
              child: File(photoPath!).existsSync()
                  ? Image.file(
                      File(photoPath!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                          color: tokens.textSecondary,
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 48,
                        color: tokens.textSecondary,
                      ),
                    ),
            ),
          ),
        ],
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: TextStyle(fontSize: 14, color: tokens.danger),
          ),
        ],
      ],
    );
  }
}
