import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/calculation_engine.dart';
import '../../core/utils/date_parse_utils.dart';
import '../../core/utils/decimal_utils.dart';
import '../../models/production_record.dart';
import '../../providers/production_provider.dart';
import '../../widgets/app_autocomplete_field.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/table_pagination_bar.dart';
import 'production_batch_matrix_screen.dart';
part 'production_inline_sheet_editable.dart';
part 'production_inline_sheet_table.dart';
part 'production_inline_sheet_rows.dart';

part 'production_inline_sheet_parts.dart';
part 'production_inline_sheet_actions.dart';

class ProductionInlineSheetView extends StatefulWidget {
  final void Function(String activeKhata, String? selectedMonthKey, DateTime? selectedDate)? onScopeChanged;
  final void Function(String machineFilter, String shiftFilter, String searchQuery)? onFiltersChanged;
  final void Function(String operatorFilter, String sampleFilter, bool unassignedOpOnly)? onExtraFiltersChanged;
  final void Function(String dateScopeMode)? onDateScopeModeChanged;
  final void Function(DateTime? rangeStart, DateTime? rangeEnd)? onDateRangeChanged;
  final List<Widget> leadingTopActions;
  final VoidCallback? onExportFilteredPdf;
  final VoidCallback? onExportFilteredExcel;

  const ProductionInlineSheetView({
    super.key,
    this.onScopeChanged,
    this.onFiltersChanged,
    this.onExtraFiltersChanged,
    this.onDateScopeModeChanged,
    this.onDateRangeChanged,
    this.leadingTopActions = const [],
    this.onExportFilteredPdf,
    this.onExportFilteredExcel,
  });

  @override
  State<ProductionInlineSheetView> createState() => _ProductionInlineSheetViewState();
}

class _ProductionInlineSheetViewState extends State<ProductionInlineSheetView> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _filterDateCtrl = TextEditingController();
  final TextEditingController _defaultEntryDateCtrl = TextEditingController(
    text: DateParseUtils.formatDmy(DateTime.now()),
  );
  final ScrollController _horizontalCtrl = ScrollController();

  String _activeKhata = '';
  String _machineFilter = 'All Machines';
  String _shiftFilter = 'All Shifts';
  String _operatorFilter = 'All Operators';
  String _sampleFilter = 'All'; // 'All', 'Real', 'Sample'
  bool _unassignedOpOnly = false;
  bool _showFilterSidebar = false;
  String _dateScopeMode = 'all'; // 'all' (Current & Previous), 'range' (Date Range), 'date' (Single Date), 'month'
  String? _selectedMonthKey; // null = All Months, or 'yyyy-MM' (e.g. '2026-12')
  DateTime? _selectedDate; // null = controlled by _dateScopeMode
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  DateTime _defaultEntryDate = DateTime.now();
  int _currentPage = 1;
  int _rowsPerPage = 25;
  int _totalMatchingSavedCount = 0;
  List<_InlineRowDraft> _drafts = [];
  String _lastSyncSignature = '';

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _matchesDateScope(DateTime d, DateTime today, DateTime yesterday) {
    switch (_dateScopeMode) {
      case 'range':
        final rDay = DateTime(d.year, d.month, d.day);
        if (_rangeStart != null) {
          final sDay = DateTime(_rangeStart!.year, _rangeStart!.month, _rangeStart!.day);
          if (rDay.isBefore(sDay)) return false;
        }
        if (_rangeEnd != null) {
          final eDay = DateTime(_rangeEnd!.year, _rangeEnd!.month, _rangeEnd!.day);
          if (rDay.isAfter(eDay)) return false;
        }
        return true;
      case 'date':
        return _selectedDate == null || _isSameDay(d, _selectedDate!);
      case 'month':
        if (_selectedMonthKey == null) return true;
        final parts = _selectedMonthKey!.split('-');
        return parts.length == 2 &&
            d.year == int.tryParse(parts[0]) &&
            d.month == int.tryParse(parts[1]);
      case 'all':
      default:
        return true;
    }
  }

  void _notifyScope() {
    widget.onScopeChanged?.call(_activeKhata, _selectedMonthKey, _selectedDate);
    widget.onFiltersChanged?.call(_machineFilter, _shiftFilter, _searchCtrl.text.trim());
    widget.onExtraFiltersChanged?.call(_operatorFilter, _sampleFilter, _unassignedOpOnly);
    widget.onDateScopeModeChanged?.call(_dateScopeMode);
    widget.onDateRangeChanged?.call(_rangeStart, _rangeEnd);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _filterDateCtrl.dispose();
    _defaultEntryDateCtrl.dispose();
    _horizontalCtrl.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  void _normalizeDraftDate(_InlineRowDraft d) {
    final parsed = DateParseUtils.parseFlexibleDmy(d.dateCtrl.text);
    if (parsed != null) {
      final formatted = DateParseUtils.formatDmy(parsed);
      final changed = d.date.year != parsed.year ||
          d.date.month != parsed.month ||
          d.date.day != parsed.day;
      setState(() {
        d.date = parsed;
        if (d.dateCtrl.text != formatted) {
          d.dateCtrl.text = formatted;
        }
        if (changed) d.isDirty = true;
      });
    }
  }

  void _applyFilterDateInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _selectedDate = null;
        _rangeStart = null;
        _rangeEnd = null;
        _dateScopeMode = 'all';
        _currentPage = 1;
        _filterDateCtrl.clear();
        _lastSyncSignature = '';
      });
      _notifyScope();
      return;
    }
    final parsed = DateParseUtils.parseFlexibleDmy(trimmed);
    if (parsed != null) {
      final fmt = DateParseUtils.formatDmy(parsed);
      setState(() {
        _selectedDate = parsed;
        _selectedMonthKey = null;
        _dateScopeMode = 'date';
        _currentPage = 1;
        _defaultEntryDate = parsed;
        _filterDateCtrl.text = fmt;
        _defaultEntryDateCtrl.text = fmt;
        _lastSyncSignature = '';
      });
      _notifyScope();
    }
  }

  void _sortDrafts() {
    // Sort Date-wise (newest first), then Machine No. ascending (Day & Night together per machine), then Day before Night
    _drafts.sort((a, b) {
      final aDate = DateTime(a.date.year, a.date.month, a.date.day);
      final bDate = DateTime(b.date.year, b.date.month, b.date.day);
      final dateCmp = bDate.compareTo(aDate);
      if (dateCmp != 0) return dateCmp;
      final machineCmp = a.machineNo.compareTo(b.machineNo);
      if (machineCmp != 0) return machineCmp;
      final aShiftRank = a.shift.toLowerCase() == 'day' ? 0 : 1;
      final bShiftRank = b.shift.toLowerCase() == 'day' ? 0 : 1;
      return aShiftRank.compareTo(bShiftRank);
    });
  }

  List<String> _uniqueMachinesForKhata(ProductionProvider provider, String khata) {
    final seen = <String>{};
    final result = <String>[];
    final source = khata == 'All Khatas'
        ? provider.machines
        : provider.getMachinesForAccount(khata);
    for (final m in source) {
      if (!m.isActive) continue;
      final no = m.machineNo.trim().toUpperCase();
      if (no.isNotEmpty && seen.add(no)) {
        result.add(no);
      }
    }
    result.sort();
    return result;
  }

  void _copyDayToNight(_InlineRowDraft dayDraft, ProductionProvider provider) {
    setState(() {
      final nightIdx = _drafts.indexWhere(
        (x) =>
            x.khata.trim().toLowerCase() == dayDraft.khata.trim().toLowerCase() &&
            x.machineNo.trim().toUpperCase() == dayDraft.machineNo.trim().toUpperCase() &&
            x.shift.toLowerCase() == 'night' &&
            _isSameDay(x.date, dayDraft.date),
      );
      if (nightIdx >= 0) {
        final n = _drafts[nightIdx];
        if (n.existingId != null && !n.isEditingSaved) {
          n.isEditingSaved = true;
        }
        n.designCtrl.text = dayDraft.designCtrl.text;
        n.itemCtrl.text = dayDraft.itemCtrl.text;
        n.embTimeCtrl.text = dayDraft.embTimeCtrl.text;
        n.headsCtrl.text = dayDraft.headsCtrl.text;
        n.rateCtrl.text = dayDraft.rateCtrl.text;
        n.meterCtrl.text = dayDraft.meterCtrl.text;
        n.calculationMethod = dayDraft.calculationMethod;
        n.isDirty = true;
      } else {
        final alreadySavedInDb = provider.allRecords.any(
          (r) =>
              r.accountName.trim().toLowerCase() == dayDraft.khata.trim().toLowerCase() &&
              r.machineNo.trim().toUpperCase() == dayDraft.machineNo.trim().toUpperCase() &&
              r.shift.toLowerCase() == 'night' &&
              _isSameDay(r.date, dayDraft.date),
        );
        if (alreadySavedInDb) {
          AppSnackBar.showWarning(
            context,
            message: 'Night entry for ${dayDraft.khata} / ${dayDraft.machineNo} on ${DateParseUtils.formatDmy(dayDraft.date)} is already saved.',
          );
          return;
        }
        final machineObj = provider.getMachinesForAccount(dayDraft.khata).where((x) => x.machineNo == dayDraft.machineNo).firstOrNull;
        final autoOp = provider.singleAutoOperatorForMachine(
              dayDraft.khata,
              dayDraft.machineNo,
              fallbackDefault: machineObj?.defaultOperator ?? '',
            ) ??
            '';
        _drafts.add(_InlineRowDraft(
          khata: dayDraft.khata,
          date: dayDraft.date,
          shift: 'Night',
          machineNo: dayDraft.machineNo,
          calculationMethod: dayDraft.calculationMethod,
          isUserDraft: true,
          operatorName: autoOp,
          designNo: dayDraft.designCtrl.text,
          itemType: dayDraft.itemCtrl.text,
          embTime: dayDraft.embTimeCtrl.text,
          heads: dayDraft.headsCtrl.text,
          rate: dayDraft.rateCtrl.text,
          meter: dayDraft.meterCtrl.text,
        ));
        _sortDrafts();
      }
    });
    AppSnackBar.showSuccess(
      context,
      message: 'Copied ${dayDraft.machineNo} setup to Night shift!',
    );
  }

  void _autoFillFromDesign(
    _InlineRowDraft draft,
    ProductionProvider provider, {
    bool silentNoRebuild = false,
  }) {
    final dNo = draft.designCtrl.text.trim();
    final itemKey = draft.itemCtrl.text.trim();
    final match = dNo.isNotEmpty
        ? provider.latestRecordForDesign(
            dNo,
            accountName: draft.khata,
            machineNo: draft.machineNo,
            itemType: itemKey,
          )
        : null;
    if (match != null) {
      void apply() {
        if (match.rate > 0) {
          draft.rateCtrl.text = DecimalUtils.formatInput(match.rate, blankIfZero: false);
        } else {
          final fallbackRate = provider.settings.defaultRateForItem(
            itemKey.isNotEmpty ? itemKey : match.itemType,
          );
          if (fallbackRate != null) {
            draft.rateCtrl.text = DecimalUtils.formatInput(fallbackRate, blankIfZero: false);
          }
        }
        if (match.heads > 0) {
          draft.headsCtrl.text = '${match.heads}';
        }
        if (match.embDesignTime.isNotEmpty && draft.embTimeCtrl.text.trim().isEmpty) {
          draft.embTimeCtrl.text = match.embDesignTime;
        }
        if (match.itemType.isNotEmpty && draft.itemCtrl.text.trim().isEmpty) {
          draft.itemCtrl.text = match.itemType;
        }
        draft.isDirty = true;
      }

      if (silentNoRebuild) {
        apply();
      } else {
        setState(apply);
      }
      return;
    }

    // No prior design record — apply configured Default Rate for the selected Design Item
    final itemRate = provider.settings.defaultRateForItem(itemKey);
    if (itemRate != null) {
      if (silentNoRebuild) {
        draft.rateCtrl.text = DecimalUtils.formatInput(itemRate, blankIfZero: false);
        draft.isDirty = true;
      } else {
        setState(() {
          draft.rateCtrl.text = DecimalUtils.formatInput(itemRate, blankIfZero: false);
          draft.isDirty = true;
        });
      }
    }
  }

  List<({FocusNode focus, TextEditingController? ctrl, bool enabled})> _rowCellOrder(_InlineRowDraft d) {
    final meterEnabled = d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected;
    return [
      (focus: d.dateFocus, ctrl: d.dateCtrl, enabled: true),
      (focus: d.operatorFocus, ctrl: d.operatorCtrl, enabled: true),
      (focus: d.frameFocus, ctrl: d.frameCtrl, enabled: true),
      (focus: d.tBreakFocus, ctrl: d.tBreakCtrl, enabled: true),
      (focus: d.stitchFocus, ctrl: d.stitchCtrl, enabled: true),
      (focus: d.designFocus, ctrl: d.designCtrl, enabled: true),
      (focus: d.embTimeFocus, ctrl: d.embTimeCtrl, enabled: true),
      (focus: d.itemFocus, ctrl: d.itemCtrl, enabled: true),
      (focus: d.meterFocus, ctrl: d.meterCtrl, enabled: meterEnabled),
      (focus: d.headsFocus, ctrl: d.headsCtrl, enabled: true),
      (focus: d.rateFocus, ctrl: d.rateCtrl, enabled: true),
      (focus: d.notesFocus, ctrl: d.notesCtrl, enabled: true),
    ];
  }

  KeyEventResult _handleSheetArrowKey(KeyEvent event, List<_InlineRowDraft> visibleDrafts) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isUp = key == LogicalKeyboardKey.arrowUp;
    final isDown = key == LogicalKeyboardKey.arrowDown;
    final isLeft = key == LogicalKeyboardKey.arrowLeft;
    final isRight = key == LogicalKeyboardKey.arrowRight;
    if (!isUp && !isDown && !isLeft && !isRight) return KeyEventResult.ignored;

    for (int r = 0; r < visibleDrafts.length; r++) {
      final cells = _rowCellOrder(visibleDrafts[r]);
      for (int c = 0; c < cells.length; c++) {
        if (!cells[c].focus.hasFocus) continue;
        if (isUp && r > 0) {
          for (int prevRow = r - 1; prevRow >= 0; prevRow--) {
            final targetDraft = visibleDrafts[prevRow];
            if (targetDraft.isPlaceholder || (targetDraft.existingId != null && !targetDraft.isEditingSaved)) continue;
            final targetRow = _rowCellOrder(targetDraft);
            if (targetRow[c].enabled) {
              FocusScope.of(context).requestFocus(targetRow[c].focus);
              return KeyEventResult.handled;
            }
          }
        } else if (isDown && r < visibleDrafts.length - 1) {
          for (int nextRow = r + 1; nextRow < visibleDrafts.length; nextRow++) {
            final targetDraft = visibleDrafts[nextRow];
            if (targetDraft.isPlaceholder || (targetDraft.existingId != null && !targetDraft.isEditingSaved)) continue;
            final targetRow = _rowCellOrder(targetDraft);
            if (targetRow[c].enabled) {
              FocusScope.of(context).requestFocus(targetRow[c].focus);
              return KeyEventResult.handled;
            }
          }
        } else if (isLeft) {
          final ctrl = cells[c].ctrl;
          final atStart = ctrl == null ||
              ctrl.text.isEmpty ||
              (ctrl.selection.isCollapsed && ctrl.selection.baseOffset <= 0);
          if (atStart) {
            for (int prev = c - 1; prev >= 0; prev--) {
              if (cells[prev].enabled) {
                FocusScope.of(context).requestFocus(cells[prev].focus);
                return KeyEventResult.handled;
              }
            }
          }
        } else if (isRight) {
          final ctrl = cells[c].ctrl;
          final atEnd = ctrl == null ||
              ctrl.text.isEmpty ||
              (ctrl.selection.isCollapsed && ctrl.selection.baseOffset >= ctrl.text.length);
          if (atEnd) {
            for (int next = c + 1; next < cells.length; next++) {
              if (cells[next].enabled) {
                FocusScope.of(context).requestFocus(cells[next].focus);
                return KeyEventResult.handled;
              }
            }
          }
        }
        return KeyEventResult.ignored;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  @override
  Widget build(BuildContext context) => _buildInlineSheetBody(context);

  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }
}
