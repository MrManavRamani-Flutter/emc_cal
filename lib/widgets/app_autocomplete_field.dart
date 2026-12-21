import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';

/// A desktop-first searchable autocomplete field with:
/// - Reliable Up / Down / PageUp / PageDown / Enter / Escape handling
/// - Unified keyboard + mouse-hover bold theme-colored selection highlight
/// - Viewport-preserving scroll (scrolls only when the highlighted row leaves view)
class AppAutocompleteField<T extends Object> extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String initialText;
  final List<T> Function(String query) optionsBuilder;
  final String Function(T option) displayStringForOption;
  final void Function(T option) onSelected;
  final void Function(String value)? onChanged;
  final void Function(String value)? onFieldSubmitted;
  final InputDecoration decoration;
  final TextStyle? style;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;
  final Color? accentColor;
  final double minOverlayWidth;
  final double maxOverlayWidth;
  final double maxOverlayHeight;
  final Widget Function(BuildContext context, T option, bool isHighlighted)? itemBuilder;

  const AppAutocompleteField({
    super.key,
    this.controller,
    this.focusNode,
    this.initialText = '',
    required this.optionsBuilder,
    required this.displayStringForOption,
    required this.onSelected,
    this.onChanged,
    this.onFieldSubmitted,
    required this.decoration,
    this.style,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.accentColor,
    this.minOverlayWidth = 180,
    this.maxOverlayWidth = 280,
    this.maxOverlayHeight = 220,
    this.itemBuilder,
  });

  @override
  State<AppAutocompleteField<T>> createState() => _AppAutocompleteFieldState<T>();
}

class _AppAutocompleteFieldState<T extends Object> extends State<AppAutocompleteField<T>> {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();
  final ScrollController _scrollController = ScrollController();

  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;

  TextEditingController get _ctrl => widget.controller ?? _internalController!;
  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  List<T> _options = <T>[];
  int _highlightedIndex = 0;
  final Map<int, BuildContext> _itemContexts = {};

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.initialText);
    }
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _focusNode.addListener(_handleFocusChange);
    _focusNode.onKeyEvent = _handleKeyEvent;
  }

  @override
  void didUpdateWidget(covariant AppAutocompleteField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(_handleFocusChange);
      if (widget.focusNode != null && _internalFocusNode == null) {
        // Switched external focusNode
      }
      _focusNode.addListener(_handleFocusChange);
      _focusNode.onKeyEvent = _handleKeyEvent;
    } else {
      _focusNode.onKeyEvent = _handleKeyEvent;
    }
    if (widget.controller == null &&
        oldWidget.initialText != widget.initialText &&
        _ctrl.text != widget.initialText &&
        !_focusNode.hasFocus) {
      _ctrl.text = widget.initialText;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _refreshOptions({bool resetIndex = true}) {
    final next = widget.optionsBuilder(_ctrl.text);
    _options = next;
    if (_options.isEmpty) {
      _highlightedIndex = 0;
      if (_overlayController.isShowing) {
        _overlayController.hide();
      }
    } else {
      if (resetIndex) {
        final currentText = _ctrl.text.trim().toLowerCase();
        final exactIdx = currentText.isEmpty
            ? -1
            : _options.indexWhere(
                (o) => widget.displayStringForOption(o).trim().toLowerCase() == currentText,
              );
        _highlightedIndex = exactIdx >= 0 ? exactIdx : 0;
      } else {
        _highlightedIndex = _highlightedIndex.clamp(0, _options.length - 1);
      }
      if (_focusNode.hasFocus && !_overlayController.isShowing) {
        _overlayController.show();
      }
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    if (_focusNode.hasFocus) {
      setState(() {
        _refreshOptions(resetIndex: true);
      });
      if (_options.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _ensureHighlightedVisible(centerIfOutOfView: true);
        });
      }
    } else {
      // Delay hiding slightly so pointer tap on an overlay item registers first.
      Future.delayed(const Duration(milliseconds: 140), () {
        if (mounted && !_focusNode.hasFocus && _overlayController.isShowing) {
          _overlayController.hide();
        }
      });
    }
  }

  void _ensureHighlightedVisible({bool centerIfOutOfView = false, int direction = 0}) {
    final itemCtx = _itemContexts[_highlightedIndex];
    if (itemCtx != null && itemCtx.mounted) {
      Scrollable.ensureVisible(
        itemCtx,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        alignmentPolicy: centerIfOutOfView
            ? ScrollPositionAlignmentPolicy.explicit
            : (direction < 0
                ? ScrollPositionAlignmentPolicy.keepVisibleAtStart
                : ScrollPositionAlignmentPolicy.keepVisibleAtEnd),
        alignment: 0.5,
      );
      return;
    }
    if (!_scrollController.hasClients || _options.isEmpty) return;
    const approxItemHeight = 36.0;
    final pos = _scrollController.position;
    final viewport = pos.viewportDimension;
    final maxScroll = pos.maxScrollExtent;
    final top = _highlightedIndex * approxItemHeight;
    final bottom = top + approxItemHeight;
    if (bottom > pos.pixels + viewport) {
      _scrollController.jumpTo((bottom - viewport + 8).clamp(0.0, maxScroll));
    } else if (top < pos.pixels) {
      _scrollController.jumpTo((top - 4).clamp(0.0, maxScroll));
    }
  }

  void _moveHighlight(int delta) {
    if (_options.isEmpty) {
      _refreshOptions(resetIndex: true);
      if (_options.isEmpty) return;
    }
    if (!_overlayController.isShowing) {
      _overlayController.show();
    }
    setState(() {
      _highlightedIndex = (_highlightedIndex + delta).clamp(0, _options.length - 1);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensureHighlightedVisible(direction: delta);
    });
  }

  void _selectOption(T option) {
    final text = widget.displayStringForOption(option);
    _ctrl.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    widget.onSelected(option);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.pageDown && _overlayController.isShowing) {
      _moveHighlight(5);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.pageUp && _overlayController.isShowing) {
      _moveHighlight(-5);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape && _overlayController.isShowing) {
      _overlayController.hide();
      return KeyEventResult.handled;
    }
    if ((event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
        _overlayController.isShowing &&
        _options.isNotEmpty) {
      final idx = _highlightedIndex.clamp(0, _options.length - 1);
      _selectOption(_options[idx]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = AppTheme.boldHighlight(context, widget.accentColor);

    return CompositedTransformTarget(
      link: _layerLink,
      child: OverlayPortal(
        controller: _overlayController,
        overlayChildBuilder: (overlayCtx) {
          if (_options.isEmpty) return const SizedBox.shrink();
          _itemContexts.clear();

          final screenSize = MediaQuery.of(context).size;
          final box = context.findRenderObject() as RenderBox?;
          final targetPos = box != null && box.hasSize ? box.localToGlobal(Offset.zero) : Offset.zero;
          final targetSize = box != null && box.hasSize ? box.size : Size.zero;

          final spaceBelow = screenSize.height - (targetPos.dy + targetSize.height) - 8.0;
          final spaceAbove = targetPos.dy - 8.0;
          final openUp = spaceBelow < widget.maxOverlayHeight && spaceAbove > spaceBelow;
          final availH = (openUp ? spaceAbove : spaceBelow).clamp(90.0, widget.maxOverlayHeight);

          final overlayW = widget.maxOverlayWidth.clamp(widget.minOverlayWidth, screenSize.width - 16.0);
          double dx = 0.0;
          if (targetPos.dx + overlayW > screenSize.width - 8.0) {
            dx = (screenSize.width - 8.0 - overlayW) - targetPos.dx;
          }
          if (targetPos.dx + dx < 8.0) {
            dx = 8.0 - targetPos.dx;
          }

          return Positioned(
            width: overlayW,
            child: CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: openUp ? Alignment.topLeft : Alignment.bottomLeft,
              followerAnchor: openUp ? Alignment.bottomLeft : Alignment.topLeft,
              offset: Offset(dx, openUp ? -4 : 4),
              child: TapRegion(
                onTapOutside: (_) {
                  if (_overlayController.isShowing && !_focusNode.hasFocus) {
                    _overlayController.hide();
                  }
                },
                child: Material(
                  elevation: 10,
                  borderRadius: BorderRadius.circular(8),
                  color: AppTheme.cardBg(context),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: themeColor.withValues(alpha: 0.45)),
                    ),
                    constraints: BoxConstraints(
                      minWidth: widget.minOverlayWidth,
                      maxWidth: overlayW,
                      maxHeight: availH,
                    ),
                    child: SizedBox(
                      height: availH <= 40.0 ? availH : (_options.length * 40.0 + 10.0).clamp(40.0, availH),
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: _options.length,
                      itemBuilder: (itemCtx, index) {
                        _itemContexts[index] = itemCtx;
                        final opt = _options[index];
                        final isHighlighted = index == _highlightedIndex;
                        return MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) {
                            if (_highlightedIndex != index) {
                              setState(() => _highlightedIndex = index);
                            }
                          },
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _selectOption(opt),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isHighlighted ? themeColor : Colors.transparent,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                              child: widget.itemBuilder != null
                                  ? widget.itemBuilder!(itemCtx, opt, isHighlighted)
                                  : Text(
                                      widget.displayStringForOption(opt),
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: AppTheme.fontSmPlus,
                                        fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
                                        color: isHighlighted
                                            ? Colors.white
                                            : AppTheme.textPrimary(context),
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: TextFormField(
          controller: _ctrl,
          focusNode: _focusNode,
          textInputAction: widget.onFieldSubmitted != null ? TextInputAction.done : TextInputAction.next,
          onEditingComplete: widget.onFieldSubmitted != null ? () {} : null,
          textCapitalization: widget.textCapitalization,
          style: widget.style ??
              TextStyle(
                fontSize: AppTheme.fontSmPlus,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary(context),
              ),
          decoration: widget.decoration,
          validator: widget.validator,
          onChanged: (val) {
            widget.onChanged?.call(val);
            setState(() {
              _refreshOptions(resetIndex: true);
            });
          },
          onFieldSubmitted: (val) {
            if (_overlayController.isShowing && _options.isNotEmpty) {
              final idx = _highlightedIndex.clamp(0, _options.length - 1);
              _selectOption(_options[idx]);
            } else {
              widget.onFieldSubmitted?.call(val);
            }
          },
        ),
      ),
    );
  }
}
