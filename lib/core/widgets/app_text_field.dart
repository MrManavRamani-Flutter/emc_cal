import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';

/// Standard, high-contrast text input field for OM MAVTAR GROUP forms
class AppTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hintText;
  final IconData? prefixIcon;
  final String? prefixText;
  final String? suffixText;
  final Widget? suffixIcon;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool autofocus;
  final int maxLines;
  final FocusNode? focusNode;

  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.prefixIcon,
    this.prefixText,
    this.suffixText,
    this.suffixIcon,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppTheme.isDark(context);
    final border = AppTheme.border(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);
    final accent = theme.colorScheme.primary;
    final fillBg = isDark ? AppTheme.darkNavy : AppTheme.white;
    bool isFocused = focusNode?.hasFocus ?? false;

    return StatefulBuilder(
      builder: (context, setLocalState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontMdPlus,
                fontWeight: FontWeight.w600,
                color: isFocused ? accent : textSecondary,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(height: 6),
            Focus(
              skipTraversal: true,
              onFocusChange: (focused) => setLocalState(() => isFocused = focused),
              child: AnimatedScale(
                scale: isFocused ? 1.02 : 1.0,
                duration: const Duration(milliseconds: 100),
                child: TextFormField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: autofocus,
                  readOnly: readOnly,
                  maxLines: maxLines,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  validator: validator,
                  onChanged: onChanged,
                  onTap: onTap,
                  style: TextStyle(
                    fontSize: isFocused ? 14.5 : 13.5,
                    fontWeight: isFocused ? FontWeight.w700 : FontWeight.w500,
                    color: textPrimary,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: hintText,
                    hintStyle: TextStyle(
                      fontSize: AppTheme.fontBody,
                      color: isDark ? AppTheme.slateLight : AppTheme.darkTextMuted,
                    ),
                    filled: true,
                    fillColor: isFocused ? accent.withValues(alpha: 0.06) : fillBg,
                    prefixIcon: prefixIcon != null
                        ? Icon(prefixIcon, size: 18, color: isFocused ? accent : textSecondary)
                        : null,
                    prefixText: prefixText,
                    prefixStyle: TextStyle(
                      fontSize: AppTheme.fontBodyLg,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                    suffixText: suffixText,
                    suffixStyle: TextStyle(
                      fontSize: AppTheme.fontMdPlus,
                      color: textSecondary,
                    ),
                    suffixIcon: suffixIcon,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: border, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: border, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: accent, width: 2.0),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppTheme.dangerRed, width: 1.2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
