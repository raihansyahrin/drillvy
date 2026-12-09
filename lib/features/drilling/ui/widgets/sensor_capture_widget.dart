import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

import 'photo_picker_widget.dart' show EmptyStateRow;

import 'sensor_axes_widget.dart';

const double _holdStillFontSize = 14;
const double _holdStillLineHeight = 1.4;

class SensorCaptureWidget extends StatelessWidget {
  const SensorCaptureWidget({
    super.key,
    required this.title,
    required this.unit,
    required this.scale,
    required this.reading,
    required this.isCapturing,
    required this.isUnsteady,
    required this.readOnly,
    required this.onCapture,
    this.errorText,
  });

  final String title;
  final String unit;
  final double scale;
  final SensorReadingModel? reading;
  final bool isCapturing;
  final bool isUnsteady;
  final bool readOnly;
  final VoidCallback onCapture;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return AppCard(
      borderRadius: AppTokens.radius28,
      showShadow: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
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
                      maxWidth: MediaQuery.sizeOf(context).width * 0.50,
                    ),
                    child: AppButton(
                      label: l10n.captureData,
                      variant: AppButtonVariant.outline,
                      size: AppButtonSize.compact,
                      isLoading: isCapturing,
                      semanticsLabel: '${l10n.captureData} $title',
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        onCapture();
                      },
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          if (readOnly && reading == null)
            EmptyStateRow(icon: AppIcons.activity, text: l10n.emptySensor)
          else
            SensorAxesWidget(
              title: title,
              unit: unit,
              scale: scale,
              reading: reading,
            ),
          if (isUnsteady) ...[
            const SizedBox(height: AppTokens.space12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon box has the same height as the first text line, so the
                // icon centers on line one and stays top-aligned when it wraps.
                SizedBox(
                  height:
                      MediaQuery.textScalerOf(
                        context,
                      ).scale(_holdStillFontSize) *
                      _holdStillLineHeight,
                  child: Center(
                    child: AppIcon(
                      AppIcons.warningTriangle,
                      size: AppTokens.icon20,
                      color: tokens.warning,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    l10n.holdStill,
                    style: TextStyle(
                      fontSize: _holdStillFontSize,
                      height: _holdStillLineHeight,
                      color: tokens.warning,
                    ),
                  ),
                ),
              ],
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
