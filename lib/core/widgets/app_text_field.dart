import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';

/// Standard, high-contrast text input field for OM MAVTAR GROUP forms
class AppTextField extends StatefulWidget {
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
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _isFocused;

  @override
  void initState() {
    super.initState();
    _isFocused = widget.focusNode?.hasFocus ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppTheme.isDark(context);
    final border = AppTheme.border(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);
    final accent = theme.colorScheme.primary;
    final fillBg = isDark ? AppTheme.darkNavy : AppTheme.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: AppTheme.fontMdPlus,
            fontWeight: FontWeight.w600,
            color: _isFocused ? accent : textSecondary,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 6),
        Focus(
          skipTraversal: true,
          onFocusChange: (focused) => setState(() => _isFocused = focused),
          child: AnimatedScale(
            scale: _isFocused ? 1.02 : 1.0,
            duration: const Duration(milliseconds: 100),
            child: TextFormField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              readOnly: widget.readOnly,
              maxLines: widget.maxLines,
              keyboardType: widget.keyboardType,
              inputFormatters: widget.inputFormatters,
              validator: widget.validator,
              onChanged: widget.onChanged,
              onTap: widget.onTap,
              style: TextStyle(
                fontSize: _isFocused ? 14.5 : 13.5,
                fontWeight: _isFocused ? FontWeight.w700 : FontWeight.w500,
                color: textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: widget.hintText,
                hintStyle: TextStyle(
                  fontSize: AppTheme.fontBody,
                  color: isDark ? AppTheme.slateLight : AppTheme.darkTextMuted,
                ),
                filled: true,
                fillColor: _isFocused ? accent.withValues(alpha: 0.06) : fillBg,
                prefixIcon: widget.prefixIcon != null
                    ? Icon(widget.prefixIcon, size: 18, color: _isFocused ? accent : textSecondary)
                    : null,
                prefixText: widget.prefixText,
                prefixStyle: TextStyle(
                  fontSize: AppTheme.fontBodyLg,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
                suffixText: widget.suffixText,
                suffixStyle: TextStyle(
                  fontSize: AppTheme.fontMdPlus,
                  color: textSecondary,
                ),
                suffixIcon: widget.suffixIcon,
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
  }
}
