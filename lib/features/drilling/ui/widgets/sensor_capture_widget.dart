import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

import 'sensor_axes_widget.dart';

class SensorCaptureWidget extends StatelessWidget {
  const SensorCaptureWidget({
    super.key,
    required this.title,
    required this.unit,
    required this.reading,
    required this.isCapturing,
    required this.isUnsteady,
    required this.readOnly,
    required this.onCapture,
    this.tilt,
    this.errorText,
  });

  final String title;
  final String unit;
  final SensorReadingModel? reading;
  final bool isCapturing;
  final bool isUnsteady;
  final ({double pitchDeg, double rollDeg})? tilt;
  final bool readOnly;
  final VoidCallback onCapture;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<AppTokens>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (readOnly)
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          )
        else
          Semantics(
            label: title,
            button: true,
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: isCapturing ? null : onCapture,
                child: isCapturing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(title),
              ),
            ),
          ),
        if (reading != null) ...[
          const SizedBox(height: 8),
          Text(
            l10n.xyz(
              reading!.x.toStringAsFixed(3),
              reading!.y.toStringAsFixed(3),
              reading!.z.toStringAsFixed(3),
              unit,
            ),
            style: TextStyle(fontSize: 16, color: tokens.textPrimary),
          ),
          const SizedBox(height: 4),
          SensorAxesWidget(unit: unit),
          if (tilt != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.tiltApprox(
                tilt!.pitchDeg.toStringAsFixed(1),
                tilt!.rollDeg.toStringAsFixed(1),
              ),
              style: TextStyle(fontSize: 14, color: tokens.textSecondary),
            ),
          ],
          if (isUnsteady) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: tokens.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.holdStill,
                    style: TextStyle(fontSize: 14, color: tokens.warning),
                  ),
                ),
              ],
            ),
          ],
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
