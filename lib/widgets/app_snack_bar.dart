import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/localization/app_strings.dart';
import '../providers/production_provider.dart';

/// Ultra-luxurious, decorated SnackBar notifications for Om Mavtar Group.
/// Features glowing borders, dual-line typography (Title + Message), icon badges, and smooth animations.
class AppSnackBar {
  AppSnackBar._();

  /// Validates a [FormState], focuses/scrolls to the first invalid field, and displays an error banner if any required field is empty or invalid.
  static bool validateFormOrShowError(
    BuildContext context,
    GlobalKey<FormState> formKey, {
    String message = 'Field is empty. Please fill all required (*) fields.',
  }) {
    final valid = formKey.currentState?.validate() ?? false;
    if (!valid) {
      _focusFirstInvalidField(formKey);
      showError(
        context,
        title: 'Field is Empty',
        message: message,
      );
    }
    return valid;
  }

  static void _focusFirstInvalidField(GlobalKey<FormState> formKey) {
    final formCtx = formKey.currentContext;
    if (formCtx == null) return;

    Element? firstErrorElement;
    void findErrorField(Element el) {
      if (firstErrorElement != null) return;
      if (el is StatefulElement && el.state is FormFieldState && (el.state as FormFieldState).hasError) {
        firstErrorElement = el;
        return;
      }
      el.visitChildren(findErrorField);
    }

    formCtx.visitChildElements(findErrorField);
    final errEl = firstErrorElement;
    if (errEl == null) return;

    try {
      Scrollable.ensureVisible(
        errEl,
        duration: const Duration(milliseconds: 220),
        alignment: 0.3,
      );
    } catch (e) {
      debugPrint('AppSnackBar.focusFirstError: ensureVisible skipped: $e');
    }

    FocusNode? targetNode;
    void findFocusableNode(Element el) {
      if (targetNode != null) return;
      final widget = el.widget;
      if (widget is Focus && widget.focusNode != null && widget.focusNode!.canRequestFocus) {
        targetNode = widget.focusNode;
        return;
      }
      if (widget is EditableText && widget.focusNode.canRequestFocus) {
        targetNode = widget.focusNode;
        return;
      }
      el.visitChildren(findFocusableNode);
    }

    errEl.visitChildren(findFocusableNode);
    targetNode?.requestFocus();
  }

  static String _defaultTitle(BuildContext context, String type) {
    try {
      final provider = Provider.of<ProductionProvider>(context, listen: false);
      final lang = provider.settings.appLanguage;
      switch (type) {
        case 'success':
          return AppStrings.t(lang, en: 'Success', gu: 'સફળતા', hi: 'सफलता');
        case 'error':
          return AppStrings.t(lang, en: 'Error / Failed', gu: 'ભૂલ', hi: 'त्रुटि');
        case 'warning':
          return AppStrings.t(lang, en: 'Warning / Notice', gu: 'ધ્યાન આપો', hi: 'चेतावनी');
        case 'info':
        default:
          return AppStrings.t(lang, en: 'Information', gu: 'માહિતી', hi: 'जानकारी');
      }
    } catch (err) {
      debugPrint('[app_snack_bar] $err');
      switch (type) {
        case 'success':
          return 'Success';
        case 'error':
          return 'Error / Failed';
        case 'warning':
          return 'Warning / Notice';
        case 'info':
        default:
          return 'Information';
      }
    }
  }

  /// Displays a Recycle Bin SnackBar with an inline 'Open Bin' button that auto-dismisses cleanly.
  static void showMovedToBin(
    BuildContext context, {
    required String message,
    required VoidCallback onOpenBin,
  }) {
    showSuccess(
      context,
      title: 'Recycle Bin',
      message: message,
      duration: const Duration(milliseconds: 2200),
      action: SnackBarAction(
        label: 'Open Bin',
        onPressed: onOpenBin,
      ),
    );
  }

  /// Displays an emerald-tinted success SnackBar.
  static void showSuccess(
    BuildContext context, {
    required String message,
    String? title,
    SnackBarAction? action,
    Duration duration = const Duration(milliseconds: 1800),
  }) {
    _showCustom(
      context: context,
      title: title ?? _defaultTitle(context, 'success'),
      message: message,
      icon: Icons.check_circle_rounded,
      bgColor: const Color(0xFF064E3B),
      borderColor: const Color(0xFF10B981),
      iconColor: const Color(0xFF34D399),
      action: action,
      duration: duration,
    );
  }

  /// Displays a crimson-tinted error SnackBar.
  static void showError(
    BuildContext context, {
    required String message,
    String? title,
    SnackBarAction? action,
    Duration duration = const Duration(milliseconds: 2500),
  }) {
    _showCustom(
      context: context,
      title: title ?? _defaultTitle(context, 'error'),
      message: message,
      icon: Icons.error_rounded,
      bgColor: const Color(0xFF7F1D1D),
      borderColor: const Color(0xFFEF4444),
      iconColor: const Color(0xFFF87171),
      action: action,
      duration: duration,
    );
  }

  /// Displays an amber-tinted warning SnackBar.
  static void showWarning(
    BuildContext context, {
    required String message,
    String? title,
    SnackBarAction? action,
    Duration duration = const Duration(milliseconds: 2500),
  }) {
    _showCustom(
      context: context,
      title: title ?? _defaultTitle(context, 'warning'),
      message: message,
      icon: Icons.warning_amber_rounded,
      bgColor: const Color(0xFF78350F),
      borderColor: const Color(0xFFF59E0B),
      iconColor: const Color(0xFFFBBF24),
      action: action,
      duration: duration,
    );
  }

  /// Displays an indigo-tinted info SnackBar.
  static void showInfo(
    BuildContext context, {
    required String message,
    String? title,
    SnackBarAction? action,
    Duration duration = const Duration(milliseconds: 1800),
  }) {
    _showCustom(
      context: context,
      title: title ?? _defaultTitle(context, 'info'),
      message: message,
      icon: Icons.info_outline_rounded,
      bgColor: const Color(0xFF1E1B4B),
      borderColor: const Color(0xFF6366F1),
      iconColor: const Color(0xFF818CF8),
      action: action,
      duration: duration,
    );
  }

  static OverlayEntry? _activeEntry;

  static void _dismissActive() {
    final entry = _activeEntry;
    _activeEntry = null;
    if (entry != null) {
      try {
        entry.remove();
      } catch (e) {
        debugPrint('AppSnackBar._dismissActive: overlay remove skipped: $e');
      }
    }
  }

  static void _showCustom({
    required BuildContext context,
    required String title,
    required String message,
    required IconData icon,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    SnackBarAction? action,
    required Duration duration,
  }) {
    _dismissActive();

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: 18,
        right: 24,
        child: SafeArea(
          child: Material(
            color: Colors.transparent,
            child: _TopToastBanner(
              title: title,
              message: message,
              icon: icon,
              bgColor: bgColor,
              borderColor: borderColor,
              iconColor: iconColor,
              action: action,
              duration: duration,
              onDismiss: () {
                if (_activeEntry == entry) {
                  _dismissActive();
                } else {
                  try {
                    entry.remove();
                  } catch (e) {
                    debugPrint('AppSnackBar.onDismiss: overlay remove skipped: $e');
                  }
                }
              },
            ),
          ),
        ),
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class _TopToastBanner extends StatefulWidget {
  final String title;
  final String message;
  final IconData icon;
  final Color bgColor;
  final Color borderColor;
  final Color iconColor;
  final SnackBarAction? action;
  final Duration duration;
  final VoidCallback onDismiss;

  const _TopToastBanner({
    required this.title,
    required this.message,
    required this.icon,
    required this.bgColor,
    required this.borderColor,
    required this.iconColor,
    this.action,
    required this.duration,
    required this.onDismiss,
  });

  @override
  State<_TopToastBanner> createState() => _TopToastBannerState();
}

class _TopToastBannerState extends State<_TopToastBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onDismiss();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 440),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: widget.bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: widget.borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: widget.borderColor.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
            const BoxShadow(
              color: Colors.black38,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: widget.borderColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: widget.borderColor.withValues(alpha: 0.5), width: 1),
              ),
              child: Icon(widget.icon, color: widget.iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.message,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.action != null) ...[
              const SizedBox(width: 10),
              TextButton(
                onPressed: () {
                  widget.onDismiss();
                  widget.action!.onPressed();
                },
                style: TextButton.styleFrom(
                  backgroundColor: widget.borderColor.withValues(alpha: 0.25),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: widget.borderColor, width: 1),
                  ),
                ),
                child: Text(
                  widget.action!.label,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
            const SizedBox(width: 6),
            InkWell(
              onTap: widget.onDismiss,
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 15, color: Colors.white60),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
