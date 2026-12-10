import 'dart:io';
import 'dart:typed_data';

import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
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
    this.onRemove,
    this.errorText,
  });

  final String? photoPath;
  final bool pickingPhoto;
  final bool readOnly;
  final ValueChanged<ImageSource> onPickSource;
  final VoidCallback? onRemove;
  final String? errorText;

  Future<void> _showSourceSheet(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final selected = await showAppSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSheetRow(
              leading: AppIcon(
                AppIcons.camera,
                size: AppTokens.icon24,
                color: tokens.textPrimary,
              ),
              label: l10n.camera,
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            const SizedBox(height: AppTokens.space8),
            AppSheetRow(
              leading: AppIcon(
                AppIcons.mediaImage,
                size: AppTokens.icon24,
                color: tokens.textPrimary,
              ),
              label: l10n.gallery,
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

  Future<void> _confirmAndRemove(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: l10n.deletePhotoConfirmTitle,
        message: l10n.deletePhotoConfirmBody,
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
    if (confirmed == true) {
      onRemove?.call();
    }
  }

  Future<void> _openFullscreen(BuildContext context, String path) {
    final l10n = AppLocalizations.of(context);
    return showAppFullscreenDialog<void>(
      context: context,
      builder: (dialogContext) => SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.file(
                  File(path),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: AppIcon(
                      AppIcons.mediaImageXmark,
                      size: AppTokens.icon48,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: AppTokens.space8,
              right: AppTokens.space8,
              child: Semantics(
                label: l10n.closeAction,
                button: true,
                excludeSemantics: true,
                child: IconButton(
                  tooltip: l10n.closeAction,
                  constraints: const BoxConstraints(
                    minWidth: 56,
                    minHeight: 56,
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox.square(
                      dimension: 40,
                      child: AppIcon(
                        AppIcons.xmark,
                        size: AppTokens.icon24,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final hasPhoto = photoPath != null && photoPath!.isNotEmpty;
    final actionLabel = hasPhoto ? l10n.changePhoto : l10n.takePicture;

    return AppCard(
      borderRadius: AppTokens.radius28,
      showShadow: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    l10n.photoLabel,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                if (!readOnly) ...[
                  const SizedBox(width: AppTokens.space12),
                  Flexible(
                    flex: 0,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.50,
                      ),
                      child: AppButton(
                        label: actionLabel,
                        variant: AppButtonVariant.outline,
                        size: AppButtonSize.compact,
                        isLoading: pickingPhoto,
                        semanticsLabel: actionLabel,
                        onPressed: () => _showSourceSheet(context),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (readOnly && !hasPhoto) ...[
            const SizedBox(height: AppTokens.space16),
            EmptyStateRow(icon: AppIcons.mediaImage, text: l10n.emptyPhoto),
          ],
          if (hasPhoto) ...[
            const SizedBox(height: AppTokens.space16),
            _PhotoPreviewBox(
              photoPath: photoPath!,
              canRemove: !readOnly && !pickingPhoto,
              onTap: () => _openFullscreen(context, photoPath!),
              onRemoveTap: () => _confirmAndRemove(context),
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              errorText!,
              style: TextStyle(fontSize: 14, color: tokens.danger),
            ),
          ],
        ],
      ),
    );
  }
}

class _PhotoPreviewBox extends StatefulWidget {
  const _PhotoPreviewBox({
    required this.photoPath,
    required this.canRemove,
    required this.onTap,
    required this.onRemoveTap,
  });

  final String photoPath;
  final bool canRemove;
  final VoidCallback onTap;
  final VoidCallback onRemoveTap;

  @override
  State<_PhotoPreviewBox> createState() => _PhotoPreviewBoxState();
}

class _PhotoPreviewBoxState extends State<_PhotoPreviewBox> {
  static const double _minAspectRatio = 3 / 4;
  static const double _maxAspectRatio = 16 / 9;

  double _aspectRatio = 4 / 3;
  ImageStream? _imageStream;
  ImageStreamListener? _listener;

  @override
  void initState() {
    super.initState();
    _resolveAspectRatio();
  }

  @override
  void didUpdateWidget(_PhotoPreviewBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoPath != widget.photoPath) {
      _aspectRatio = 4 / 3;
      _resolveAspectRatio();
    }
  }

  @override
  void dispose() {
    _detachStream();
    super.dispose();
  }

  void _detachStream() {
    if (_imageStream != null && _listener != null) {
      _imageStream!.removeListener(_listener!);
    }
    _imageStream = null;
    _listener = null;
  }

  void _resolveAspectRatio() {
    _detachStream();
    final file = File(widget.photoPath);
    if (!file.existsSync()) return;
    final length = file.lengthSync();
    if (length == 0) return;

    final syncRatio = _readImageAspectRatioSync(file, length);
    if (syncRatio != null) {
      _aspectRatio = syncRatio.clamp(_minAspectRatio, _maxAspectRatio);
      return;
    }

    final provider = FileImage(file);
    final stream = provider.resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((info, _) {
      final w = info.image.width.toDouble();
      final h = info.image.height.toDouble();
      if (mounted && w > 0 && h > 0) {
        final clamped = (w / h).clamp(_minAspectRatio, _maxAspectRatio);
        if ((_aspectRatio - clamped).abs() > 0.001) {
          setState(() => _aspectRatio = clamped);
        }
      }
      _detachStream();
    }, onError: (_, _) => _detachStream());
    _imageStream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  static double? _readImageAspectRatioSync(File file, int length) {
    RandomAccessFile? raf;
    try {
      raf = file.openSync();
      final head = raf.readSync(length < 4096 ? length : 4096);
      // PNG: 8-byte signature + IHDR length/type + width(16..19), height(20..23).
      if (head.length >= 24 &&
          head[0] == 0x89 &&
          head[1] == 0x50 &&
          head[2] == 0x4E &&
          head[3] == 0x47) {
        final data = ByteData.sublistView(head);
        final w = data.getUint32(16);
        final h = data.getUint32(20);
        if (w > 0 && h > 0) return w / h;
      }
      // GIF: 'GIF8' + width(6..7 LE), height(8..9 LE).
      if (head.length >= 10 &&
          head[0] == 0x47 &&
          head[1] == 0x49 &&
          head[2] == 0x46) {
        final data = ByteData.sublistView(head);
        final w = data.getUint16(6, Endian.little);
        final h = data.getUint16(8, Endian.little);
        if (w > 0 && h > 0) return w / h;
      }
      // JPEG: scan SOF0..SOF3 / SOF5..SOF15 segments in first 4 KB.
      if (head.length >= 4 && head[0] == 0xFF && head[1] == 0xD8) {
        var i = 2;
        while (i + 3 < head.length) {
          if (head[i] != 0xFF) break;
          while (i < head.length && head[i] == 0xFF) {
            i++;
          }
          if (i >= head.length) break;
          final marker = head[i];
          i++;
          if (marker == 0xD9 || marker == 0xDA) break;
          if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) continue;
          if (i + 1 >= head.length) break;
          final segLen = (head[i] << 8) | head[i + 1];
          final isSof =
              (marker >= 0xC0 && marker <= 0xC3) ||
              (marker >= 0xC5 && marker <= 0xC7) ||
              (marker >= 0xC9 && marker <= 0xCB) ||
              (marker >= 0xCD && marker <= 0xCF);
          if (isSof && i + 6 < head.length) {
            final h = (head[i + 3] << 8) | head[i + 4];
            final w = (head[i + 5] << 8) | head[i + 6];
            if (w > 0 && h > 0) return w / h;
          }
          if (segLen < 2) break;
          i += segLen;
        }
      }
    } catch (_) {
      return null;
    } finally {
      raf?.closeSync();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final file = File(widget.photoPath);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final cacheWidth = (boxWidth * dpr).round().clamp(1, 2048);

        // Centered in the card: a portrait photo is narrower than the card.
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radius20),
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: widget.onTap,
                    child: AspectRatio(
                      aspectRatio: _aspectRatio,
                      child: ColoredBox(
                        color: tokens.fieldFill,
                        child: file.existsSync()
                            ? Image.file(
                                file,
                                fit: BoxFit.cover,
                                cacheWidth: cacheWidth,
                                errorBuilder: (context, error, stackTrace) =>
                                    Center(
                                      child: AppIcon(
                                        AppIcons.mediaImageXmark,
                                        size: AppTokens.icon48,
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                              )
                            : Center(
                                child: AppIcon(
                                  AppIcons.mediaImageXmark,
                                  size: AppTokens.icon48,
                                  color: tokens.textSecondary,
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (widget.canRemove)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Semantics(
                        label: l10n.removePhotoLabel,
                        button: true,
                        excludeSemantics: true,
                        child: InkResponse(
                          onTap: widget.onRemoveTap,
                          radius: AppTokens.radius28,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 56,
                              minHeight: 56,
                            ),
                            child: Center(
                              child: SizedBox.square(
                                dimension: 32,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const AppIcon(
                                    AppIcons.xmark,
                                    size: AppTokens.icon16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class EmptyStateRow extends StatelessWidget {
  const EmptyStateRow({required this.icon, required this.text, super.key});

  final AppIcons icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      children: [
        AppIcon(icon, size: AppTokens.icon24, color: tokens.textSecondary),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: tokens.textSecondary),
          ),
        ),
      ],
    );
  }
}
