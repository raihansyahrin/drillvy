import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class HoleIdFieldWidget extends StatelessWidget {
  const HoleIdFieldWidget({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.readOnly,
    required this.onChanged,
    this.suggestedHoleId,
    this.errorText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool readOnly;
  final ValueChanged<String> onChanged;
  final String? suggestedHoleId;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    // R7-11: full outline. Neutral when idle, orange only while focused.
    OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radius12),
      borderSide: BorderSide(color: color, width: width),
    );
    final idle = outline(tokens.border, 1);
    final focused = outline(tokens.primary, 2);
    final error = outline(tokens.danger, 2);
    // Filled: same border as the Date and Status tiles (AppFieldTile default).
    final filled = outline(tokens.draftAccent.withValues(alpha: 0.4), 1);

    return AppCard(
      borderRadius: AppTokens.radius28,
      showShadow: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionLabel(l10n.fieldHoleId),
          const SizedBox(height: AppTokens.space8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => TextField(
              controller: controller,
              focusNode: focusNode,
              readOnly: readOnly,
              maxLength: AppLimits.maxHoleIdLength,
              cursorColor: tokens.primary,
              textAlignVertical: TextAlignVertical.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
                height: 1.2,
              ),
              decoration: InputDecoration(
                filled: false,
                hintText: suggestedHoleId ?? l10n.holeIdHint,
                hintStyle: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: tokens.textSecondary.withValues(alpha: 0.45),
                ),
                errorText: errorText,
                errorStyle: TextStyle(fontSize: 14, color: tokens.danger),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space16,
                  vertical: AppTokens.space12,
                ),
                border: idle,
                enabledBorder: value.text.trim().isEmpty ? idle : filled,
                focusedBorder: focused,
                errorBorder: error,
                focusedErrorBorder: error,
              ),
              buildCounter:
                  (
                    context, {
                    required currentLength,
                    required isFocused,
                    required maxLength,
                  }) {
                    if (maxLength == null || currentLength < maxLength - 10) {
                      return null;
                    }
                    return Text(
                      '$currentLength/$maxLength',
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                    );
                  },
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              onChanged: onChanged,
            ),
          ),
          if (!readOnly && suggestedHoleId != null)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                if (value.text.trim().isNotEmpty) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: AppTokens.space8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.suggestionCaption,
                        style: TextStyle(
                          fontSize: 12,
                          color: tokens.textSecondary,
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: l10n.useSuggestionSemantics(suggestedHoleId!),
                        excludeSemantics: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppTokens.radius20,
                          ),
                          onTap: () {
                            controller.value = TextEditingValue(
                              text: suggestedHoleId!,
                              selection: TextSelection.collapsed(
                                offset: suggestedHoleId!.length,
                              ),
                            );
                            onChanged(suggestedHoleId!);
                          },
                          child: SizedBox(
                            height: 56,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                height: 44,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.space16,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radius20,
                                  ),
                                  border: Border.all(
                                    color: tokens.primary,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppIcon(
                                      AppIcons.navArrowRight,
                                      size: AppTokens.icon20,
                                      color: tokens.primary,
                                    ),
                                    const SizedBox(width: AppTokens.space8),
                                    Text(
                                      l10n.useSuggestion(suggestedHoleId!),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: tokens.draftAccent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
