import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_icon.dart';

/// Option row for bottom sheets: 56 dp field-fill row, radius 16.
/// The selected row gets an accent border and a check icon.
class AppSheetRow extends StatelessWidget {
  const AppSheetRow({
    required this.label,
    required this.onTap,
    this.leading,
    this.selected = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final Widget? leading;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(AppTokens.radius16);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: selected
            ? Border.all(color: tokens.draftAccent, width: 1.5)
            : null,
      ),
      child: Material(
        color: tokens.fieldFill,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space12,
              ),
              child: Row(
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: AppTokens.space12),
                  ],
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  if (selected)
                    AppIcon(
                      AppIcons.check,
                      size: AppTokens.icon20,
                      color: tokens.primary,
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
