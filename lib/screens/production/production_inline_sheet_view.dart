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
        n.designCtrl.text = dayDraft.designCtrl.text;
        n.itemCtrl.text = dayDraft.itemCtrl.text;
        n.embTimeCtrl.text = dayDraft.embTimeCtrl.text;
        n.headsCtrl.text = dayDraft.headsCtrl.text;
        n.rateCtrl.text = dayDraft.rateCtrl.text;
        n.meterCtrl.text = dayDraft.meterCtrl.text;
        n.calculationMethod = dayDraft.calculationMethod;
        n.isDirty = true;
      } else {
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
          final targetRow = _rowCellOrder(visibleDrafts[r - 1]);
          if (targetRow[c].enabled) {
            FocusScope.of(context).requestFocus(targetRow[c].focus);
            return KeyEventResult.handled;
          }
        } else if (isDown && r < visibleDrafts.length - 1) {
          final targetRow = _rowCellOrder(visibleDrafts[r + 1]);
          if (targetRow[c].enabled) {
            FocusScope.of(context).requestFocus(targetRow[c].focus);
            return KeyEventResult.handled;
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
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    _syncDraftsIfNeeded(provider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final highlight = AppTheme.boldHighlight(context, accent);
    final khatas = provider.accounts.map((a) => a.name).toList();
    final machineOpts = _activeKhata.isNotEmpty
        ? [
            (value: 'All Machines', label: 'All Machines'),
            ...provider.machineFilterOptions(_activeKhata),
          ]
        : [(value: 'All Machines', label: 'All Machines')];

    final availableMonths = provider.allRecords
        .map((r) => '${r.date.year.toString().padLeft(4, '0')}-${r.date.month.toString().padLeft(2, '0')}')
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));

    // Grand Summary calculations across all Khatas for active filters (Date + Machine + Shift + Search)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final q = _searchCtrl.text.trim().toLowerCase();
    final Map<String, List<String>> opCache = {};

    final isAllKhatas = _activeKhata.isEmpty || _activeKhata == 'All Khatas';
    final visibleDrafts = _drafts.where((d) {
      if (!isAllKhatas && d.khata.trim().toLowerCase() != _activeKhata.trim().toLowerCase()) {
        return false;
      }
      if (!_matchesDateScope(d.date, today, yesterday)) {
        return false;
      }
      if (_machineFilter != 'All Machines') {
        final pipeIdx = _machineFilter.indexOf('|');
        if (pipeIdx > 0) {
          final fKhata = _machineFilter.substring(0, pipeIdx).trim().toLowerCase();
          final fMachine = _machineFilter.substring(pipeIdx + 1).trim().toLowerCase();
          if (d.khata.trim().toLowerCase() != fKhata ||
              d.machineNo.trim().toLowerCase() != fMachine) {
            return false;
          }
        } else if (d.machineNo != _machineFilter) {
          return false;
        }
      }
      if (_shiftFilter != 'All Shifts' && d.shift != _shiftFilter) return false;
      if (_operatorFilter != 'All Operators' &&
          d.operatorCtrl.text.trim().toLowerCase() != _operatorFilter.trim().toLowerCase()) {
        return false;
      }
      if (_sampleFilter == 'Real' && d.isSample) return false;
      if (_sampleFilter == 'Sample' && !d.isSample) return false;
      if (_unassignedOpOnly) {
        if (d.isPlaceholder) return false;
        final op = d.operatorCtrl.text.trim().toUpperCase();
        if (op.isNotEmpty && op != 'NONE') return false;
      }
      if (q.isNotEmpty) {
        return d.machineNo.toLowerCase().contains(q) ||
            d.operatorCtrl.text.toLowerCase().contains(q) ||
            d.designCtrl.text.toLowerCase().contains(q) ||
            d.itemCtrl.text.toLowerCase().contains(q) ||
            d.notesCtrl.text.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final activeDateLabel = (_dateScopeMode == 'range' && _rangeStart != null && _rangeEnd != null)
        ? '${DateFormat('dd-MM-yyyy').format(_rangeStart!)} → ${DateFormat('dd-MM-yyyy').format(_rangeEnd!)}'
        : (_dateScopeMode == 'date' && _selectedDate != null)
            ? DateFormat('dd-MM-yyyy').format(_selectedDate!)
            : (_dateScopeMode == 'month' && _selectedMonthKey != null)
                ? DateFormat('MMM yyyy').format(DateTime.parse('$_selectedMonthKey-01'))
                : 'All Dates';
    final activeExtraFilters = <String>[
      if (_machineFilter != 'All Machines') _machineFilter,
      if (_shiftFilter != 'All Shifts') _shiftFilter,
      if (_operatorFilter != 'All Operators') _operatorFilter,
      if (_sampleFilter != 'All') _sampleFilter,
      if (_unassignedOpOnly) 'No Operator',
    ];
    final activeFilterSummary = [activeDateLabel, ...activeExtraFilters].join(' • ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 0. Top Action Row: PDF + Add Production + Right Filter Sidebar Toggle
        Row(
          children: [
            ...widget.leadingTopActions,
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () async {
                final nav = Navigator.of(context);
                final providerRef = context.read<ProductionProvider>();
                await nav.push(
                  MaterialPageRoute(
                    builder: (_) => ProductionBatchMatrixScreen(
                      initialKhata: _activeKhata,
                      initialDate: _selectedDate ?? _defaultEntryDate,
                    ),
                  ),
                );
                if (!mounted) return;
                _syncDraftsIfNeeded(providerRef);
              },
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('Add Production', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: highlight,
                foregroundColor: AppTheme.contrastText(highlight),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(width: 8),
            // Khata Dropdown (All Khatas or specific Khata)
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: (_activeKhata == 'All Khatas' || khatas.contains(_activeKhata))
                      ? _activeKhata
                      : 'All Khatas',
                  isDense: true,
                  dropdownColor: AppTheme.cardBg(context),
                  icon: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: accent),
                  style: TextStyle(
                    fontSize: AppTheme.fontMd,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(context),
                  ),
                  items: [
                    DropdownMenuItem<String>(
                      value: 'All Khatas',
                      child: Text(
                        'All Khatas (${khatas.fold<int>(0, (s, k) => s + _uniqueMachinesForKhata(provider, k).length)} M)',
                      ),
                    ),
                    ...khatas.map((k) {
                      final mCount = _uniqueMachinesForKhata(provider, k).length;
                      return DropdownMenuItem<String>(
                        value: k,
                        child: Text('$k ($mCount M)'),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _activeKhata = val;
                      _machineFilter = 'All Machines';
                      _operatorFilter = 'All Operators';
                      _currentPage = 1;
                      _lastSyncSignature = '';
                    });
                    _notifyScope();
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Quick Search Box (same search behavior moved from Filter sidebar)
            SizedBox(
              width: 220,
              height: 36,
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) {
                  setState(() => _currentPage = 1);
                  _notifyScope();
                },
                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'Search M.No, Operator, D.No...',
                  hintStyle: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                  prefixIcon: Icon(Icons.search_rounded, size: 16, color: AppTheme.textMuted(context)),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 15),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                            _notifyScope();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppTheme.cardBg(context),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppTheme.border(context))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 1.5)),
                ),
              ),
            ),
            const Spacer(),
            // Active Date & Filter Indicator Pill (always shows which date/filter is applied)
            InkWell(
              onTap: () => setState(() => _showFilterSidebar = !_showFilterSidebar),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.date_range_rounded, size: 14, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      activeFilterSummary,
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: accent),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => setState(() => _showFilterSidebar = !_showFilterSidebar),
              icon: Icon(_showFilterSidebar ? Icons.chevron_right_rounded : Icons.tune_rounded, size: 16),
              label: Text(
                _showFilterSidebar ? 'Hide Filters' : 'Filters',
                style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _showFilterSidebar ? highlight : AppTheme.cardBg(context),
                foregroundColor: _showFilterSidebar ? AppTheme.contrastText(highlight) : accent,
                side: BorderSide(color: _showFilterSidebar ? highlight : accent.withValues(alpha: 0.6)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Highlighted Keyboard Shortcuts Bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.12 : 0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bolt_rounded, size: 14, color: accent),
                  const SizedBox(width: 4),
                  Text('Fast Entry Shortcuts:', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent)),
                ],
              ),
              _shortcutBadge(context, 'Ctrl / Cmd + S', 'Save & Next Machine', accent),
              _shortcutBadge(context, 'Ctrl / Cmd + Enter', 'Save & Next Machine', accent),
              _shortcutBadge(context, 'Alt + Y', 'Load Yesterday Setup', accent),
              _shortcutBadge(context, 'Time (0448)', 'Auto 04:48', accent),
              ...(() {
                final targetK = (_activeKhata.isNotEmpty && _activeKhata != 'All Khatas') ? _activeKhata : '';
                if (targetK.isEmpty) return <Widget>[];
                final khataMachs = _uniqueMachinesForKhata(provider, targetK);
                final savedToday = provider.allRecords
                    .where((r) =>
                        r.accountName.trim().toLowerCase() == targetK.trim().toLowerCase() &&
                        _isSameDay(r.date, today))
                    .map((r) => r.machineNo)
                    .toSet();
                final pendingMachs = khataMachs.where((m) => !savedToday.contains(m)).toList();
                if (pendingMachs.isEmpty) {
                  return <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: AppTheme.pillDecoration(context, color: AppTheme.successGreenDark),
                      child: const Text(
                        'All Machines Saved Today',
                        style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark),
                      ),
                    ),
                  ];
                }
                return <Widget>[
                  InkWell(
                    onTap: () {
                      final firstPending = _drafts
                          .where((d) =>
                              d.existingId == null &&
                              d.khata.trim().toLowerCase() == targetK.trim().toLowerCase() &&
                              d.machineNo == pendingMachs.first)
                          .firstOrNull;
                      if (firstPending != null) {
                        if (_horizontalCtrl.hasClients) _horizontalCtrl.jumpTo(0);
                        FocusScope.of(context).requestFocus(firstPending.operatorFocus);
                      }
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: AppTheme.pillDecoration(context, color: AppTheme.amberAccent),
                      child: Text(
                        'Pending Today (${pendingMachs.length}): ${pendingMachs.take(4).join(', ')}${pendingMachs.length > 4 ? '...' : ''}',
                        style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: AppTheme.amberAccent),
                      ),
                    ),
                  ),
                ];
              })(),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // 2. Theme-Aligned Excel Inline Spreadsheet Table + Overlay Right Filter Sidebar
        Stack(
          children: [
            CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyY, alt: true): () => _loadYesterdaySetup(provider, khatas),
          },
          child: Focus(
            skipTraversal: true,
            onKeyEvent: (_, event) => _handleSheetArrowKey(event, visibleDrafts),
            child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: LayoutBuilder(
              builder: (context, tableConstraints) {
                final bool showKhataCol = _activeKhata == 'All Khatas';
                final double availableW = tableConstraints.maxWidth.isFinite
                    ? tableConstraints.maxWidth
                    : (showKhataCol ? 1867.0 : 1785.0);
                // Fit 100% of available width on desktop/laptop (>= 960px) with zero horizontal scroll.
                final double tableWidth = math.max(960.0, availableW);
                final int totalWeight = (showKhataCol ? 76 : 0) +
                    96 + // Date
                    56 + // M.No
                    50 + // Shift
                    100 + // Operator
                    46 + // Frame
                    44 + // Break
                    74 + // Stitch
                    60 + // D.No
                    52 + // Time
                    54 + // Meter? Switch
                    62 + // Item
                    54 + // Meter
                    44 + // Heads
                    58 + // Rate
                    94 + // Amount
                    32 + // Off
                    32 + // Sample
                    88 + // Notes
                    118; // Action
                double colW(int weight) => ((tableWidth - 14) * weight) / totalWeight;

                return Scrollbar(
              controller: _horizontalCtrl,
              thumbVisibility: availableW < 960.0,
              child: SingleChildScrollView(
                controller: _horizontalCtrl,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    children: [
                      // Header
                      Container(
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                          border: Border(bottom: BorderSide(color: accent.withValues(alpha: 0.40), width: 1.5)),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                        child: Row(
                          children: [
                            if (showKhataCol) _hdr('Khata', colW(76)),
                            _hdr('Date', colW(96)),
                            _hdr('M.No', colW(56)),
                            _hdr('Shift', colW(50)),
                            _hdr('Operator', colW(100)),
                            _hdr('Frame', colW(46)),
                            _hdr('Break', colW(44)),
                            _hdr('Stitch', colW(74)),
                            _hdr('D.No', colW(60)),
                            _hdr('Time', colW(52)),
                            _hdr('Meter?', colW(54)),
                            _hdr('Item', colW(62)),
                            _hdr('Meter', colW(54)),
                            _hdr('Heads', colW(44)),
                            _hdr('₹ Rate', colW(58)),
                            _hdr('Amount', colW(94)),
                            _hdr('Off', colW(32)),
                            _hdr('Smp', colW(32)),
                            _hdr('Notes', colW(88)),
                            _hdr('Action', colW(118)),
                          ],
                        ),
                      ),
                      if (visibleDrafts.isEmpty)
                        Container(
                          height: math.max(320.0, MediaQuery.sizeOf(context).height - 280.0),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.filter_alt_off_rounded, size: 38, color: AppTheme.textMuted(context)),
                              const SizedBox(height: 10),
                              Text(
                                'No entries found for: $activeFilterSummary (${_activeKhata.isEmpty ? "All Khatas" : _activeKhata})',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Change the date filter or click "Show All Dates" to view all saved production records.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _dateScopeMode = 'all';
                                    _selectedDate = null;
                                    _selectedMonthKey = null;
                                    _filterDateCtrl.clear();
                                    _lastSyncSignature = '';
                                  });
                                  _notifyScope();
                                },
                                icon: const Icon(Icons.calendar_month_rounded, size: 15),
                                label: const Text('Show All Dates'),
                              ),
                            ],
                          ),
                        )
                      else
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: 300,
                            maxHeight: math.max(420.0, MediaQuery.sizeOf(context).height - 265.0),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                      ...visibleDrafts.asMap().entries.map((entry) {
                        final rowIdx = entry.key;
                        final d = entry.value;
                        final isLowStitch = !d.isBreakdown &&
                            d.totalStitch > 0 &&
                            d.totalStitch < provider.settings.lowProductionStitchThreshold;
                        final opKey = '${d.khata}|${d.machineNo}';
                        final allowedOps = opCache.putIfAbsent(
                          opKey,
                          () => provider
                              .operatorsForMachine(d.khata, d.machineNo)
                              .map((e) => e.name)
                              .toList()
                            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
                        );

                        final isReadOnlySaved = d.existingId != null && !d.isEditingSaved;
                        final isModifiedExisting = d.existingId != null && d.isDirty;
                        final isIncompleteHighlight = d.hasValidationError && d.missingFields.isNotEmpty;
                        if (d.existingId == null) {
                          return _buildEmptySlotPlaceholderRow(
                            context: context,
                            d: d,
                            colW: colW,
                            accent: accent,
                            isDark: isDark,
                            provider: provider,
                          );
                        }
                        if (isReadOnlySaved) {
                          return _buildReadOnlySavedRow(
                            context: context,
                            d: d,
                            rowIdx: rowIdx,
                            isLowStitch: isLowStitch,
                            colW: colW,
                            accent: accent,
                            isDark: isDark,
                            provider: provider,
                          );
                        }
                        return CallbackShortcuts(
                          bindings: {
                            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.enter, control: true): () => _saveRow(d, provider),
                            const SingleActivator(LogicalKeyboardKey.enter, meta: true): () => _saveRow(d, provider),
                          },
                          child: Container(
                          key: ObjectKey(d),
                          decoration: BoxDecoration(
                            color: isIncompleteHighlight
                                ? AppTheme.dangerRed.withValues(alpha: isDark ? 0.16 : 0.08)
                                : d.existingId == null
                                    ? accent.withValues(alpha: isDark ? 0.12 : 0.06)
                                    : isModifiedExisting
                                        ? AppTheme.amberBright.withValues(alpha: isDark ? 0.14 : 0.08)
                                        : (rowIdx.isOdd ? AppTheme.surfaceSubtle(context).withValues(alpha: 0.45) : Colors.transparent),
                            border: Border(
                              top: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.55)),
                              left: isIncompleteHighlight
                                  ? BorderSide(color: AppTheme.dangerRed, width: 3.5)
                                  : isModifiedExisting
                                      ? const BorderSide(color: AppTheme.amberBright, width: 3)
                                      : BorderSide.none,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                          child: Row(
                            children: [
                              if (_activeKhata == 'All Khatas')
                                SizedBox(
                                  width: colW(76),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: d.existingId == null
                                        ? Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(5),
                                              border: Border.all(color: accent.withValues(alpha: 0.35)),
                                            ),
                                            child: DropdownButton<String>(
                                              value: khatas.contains(d.khata) ? d.khata : (khatas.isNotEmpty ? khatas.first : null),
                                              isExpanded: true,
                                              isDense: true,
                                              underline: const SizedBox.shrink(),
                                              items: khatas
                                                  .map((k) => DropdownMenuItem(
                                                        value: k,
                                                        child: Text(k, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700)),
                                                      ))
                                                  .toList(),
                                              onChanged: (newKhata) {
                                                if (newKhata == null) return;
                                                final newMachines = _uniqueMachinesForKhata(provider, newKhata);
                                                final nextM = newMachines.isNotEmpty ? newMachines.first : d.machineNo;
                                                final machineObj = provider.getMachinesForAccount(newKhata).where((x) => x.machineNo == nextM).firstOrNull;
                                                final autoOp = provider.singleAutoOperatorForMachine(newKhata, nextM, fallbackDefault: machineObj?.defaultOperator ?? '') ?? '';
                                                setState(() {
                                                  final idx = _drafts.indexOf(d);
                                                  if (idx >= 0) {
                                                    final updated = _InlineRowDraft(
                                                      khata: newKhata,
                                                      date: d.date,
                                                      shift: d.shift,
                                                      machineNo: nextM,
                                                      calculationMethod: d.calculationMethod,
                                                      isBreakdown: d.isBreakdown,
                                                      isUserDraft: d.isUserDraft,
                                                      operatorName: autoOp,
                                                      frame: d.frameCtrl.text,
                                                      tBreak: d.tBreakCtrl.text,
                                                      designNo: d.designCtrl.text,
                                                      embTime: d.embTimeCtrl.text,
                                                      itemType: d.itemCtrl.text,
                                                      stitch: d.stitchCtrl.text,
                                                      meter: d.meterCtrl.text,
                                                      pieces: d.piecesCtrl.text,
                                                      heads: '${machineObj?.headCapacity ?? provider.settings.defaultHeads}',
                                                      rate: d.rateCtrl.text,
                                                      notes: d.notesCtrl.text,
                                                    );
                                                    _drafts[idx] = updated;
                                                    d.dispose();
                                                  }
                                                });
                                              },
                                            ),
                                          )
                                        : Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(5),
                                              border: Border.all(color: accent.withValues(alpha: 0.35)),
                                            ),
                                            child: Text(
                                              d.khata,
                                              textAlign: TextAlign.center,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                                            ),
                                          ),
                                  ),
                                ),
                              // Date cell (direct editable DD-MM-YYYY + optional calendar picker)
                              Builder(builder: (context) {
                                final isDateInvalid = d.dateCtrl.text.trim().isEmpty ||
                                    DateParseUtils.parseFlexibleDmy(d.dateCtrl.text) == null;
                                return SizedBox(
                                  width: colW(96),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: Focus(
                                      skipTraversal: true,
                                      onFocusChange: (hasFocus) {
                                        if (!hasFocus) _normalizeDraftDate(d);
                                      },
                                      child: TextField(
                                        controller: d.dateCtrl,
                                        focusNode: d.dateFocus,
                                        textInputAction: TextInputAction.done,
                                        onEditingComplete: () {},
                                        onChanged: (_) {
                                          final hadMissing = d.missingFields.remove('date');
                                          if (!d.isDirty || hadMissing) {
                                            setState(() => d.isDirty = true);
                                          }
                                        },
                                        onSubmitted: (_) {
                                          _normalizeDraftDate(d);
                                          FocusScope.of(context).requestFocus(d.operatorFocus);
                                        },
                                        style: TextStyle(
                                          fontSize: AppTheme.fontXsPlus,
                                          fontWeight: FontWeight.w700,
                                          color: isDateInvalid ? AppTheme.dangerRed : AppTheme.textPrimary(context),
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'DD-MM-YYYY',
                                          hintStyle: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textMuted(context)),
                                          filled: true,
                                          fillColor: isDateInvalid
                                              ? AppTheme.dangerRed.withValues(alpha: 0.08)
                                              : AppTheme.surfaceSubtle(context),
                                          isDense: true,
                                          contentPadding: const EdgeInsets.only(left: 4, top: 6.5, bottom: 6.5, right: 0),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(5),
                                            borderSide: BorderSide(color: isDateInvalid ? AppTheme.dangerRed : AppTheme.border(context)),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(5),
                                            borderSide: BorderSide(color: isDateInvalid ? AppTheme.dangerRed : AppTheme.border(context)),
                                          ),
                                          suffixIconConstraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                          suffixIcon: Tooltip(
                                            message: 'Pick Date from Calendar',
                                            child: InkWell(
                                              onTap: () async {
                                                final initial = DateParseUtils.parseFlexibleDmy(d.dateCtrl.text) ?? d.date;
                                                final picked = await showDatePicker(
                                                  context: context,
                                                  initialDate: initial,
                                                  firstDate: DateTime(2015),
                                                  lastDate: DateTime(2050),
                                                );
                                                if (picked != null) {
                                                  setState(() {
                                                    d.date = picked;
                                                    d.dateCtrl.text = DateParseUtils.formatDmy(picked);
                                                    d.isDirty = true;
                                                  });
                                                }
                                              },
                                              borderRadius: BorderRadius.circular(4),
                                              child: Padding(
                                                padding: const EdgeInsets.only(left: 1, right: 3),
                                                child: Icon(Icons.calendar_month_rounded, size: 12, color: accent),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              // M.No selector (unique machines for this row's Khata)
                              Builder(builder: (context) {
                                final rowMachines = _uniqueMachinesForKhata(provider, d.khata);
                                return SizedBox(
                                  width: colW(56),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: DropdownButton<String>(
                                      value: rowMachines.contains(d.machineNo)
                                          ? d.machineNo
                                          : (rowMachines.isNotEmpty ? rowMachines.first : null),
                                      isExpanded: true,
                                      isDense: true,
                                      iconSize: 14,
                                      underline: const SizedBox.shrink(),
                                      items: rowMachines
                                          .map((m) => DropdownMenuItem(
                                                value: m,
                                                child: Text(
                                                  m,
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  overflow: TextOverflow.visible,
                                                  style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                                                ),
                                              ))
                                          .toList(),
                                    onChanged: (v) {
                                      if (v == null) return;
                                      setState(() {
                                        d.machineNo = v;
                                        final machineObj = provider.getMachinesForAccount(d.khata).where((x) => x.machineNo == v).firstOrNull;
                                        if (machineObj != null && machineObj.headCapacity > 0) {
                                          d.headsCtrl.text = '${machineObj.headCapacity}';
                                        }
                                        final validOps = provider.operatorsForMachine(d.khata, v).map((e) => e.name).toList();
                                        if (!validOps.any((op) => op.toLowerCase() == d.operatorCtrl.text.trim().toLowerCase())) {
                                          d.operatorCtrl.text = provider.singleAutoOperatorForMachine(d.khata, v, fallbackDefault: machineObj?.defaultOperator ?? '') ?? '';
                                        }
                                        d.isDirty = true;
                                      });
                                    },
                                  ),
                                  ),
                                );
                              }),
                              // Shift toggle
                              SizedBox(
                                width: colW(50),
                                child: Center(
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      d.shift = d.shift == 'Day' ? 'Night' : 'Day';
                                      d.isDirty = true;
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: d.shift == 'Day' ? Colors.amber.withValues(alpha: 0.2) : Colors.indigo.withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        d.shift,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: const TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Strict Operator Autocomplete (A-Z, Up/Down/Enter, shows all when empty)
                              SizedBox(
                                width: colW(100),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: AppAutocompleteField<String>(
                                    controller: d.operatorCtrl,
                                    focusNode: d.operatorFocus,
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    optionsBuilder: (q) {
                                      final currentOp = d.operatorCtrl.text.trim();
                                      final opsWithNone = <String>[
                                        'NONE',
                                        ...allowedOps,
                                        if (d.existingId != null &&
                                            currentOp.isNotEmpty &&
                                            currentOp.toUpperCase() != 'NONE' &&
                                            !allowedOps.any((op) => op.toLowerCase() == currentOp.toLowerCase()))
                                          currentOp,
                                      ];
                                      final t = q.trim().toLowerCase();
                                      if (t.isEmpty || opsWithNone.any((op) => op.toLowerCase() == t)) {
                                        return opsWithNone;
                                      }
                                      return [
                                        'NONE',
                                        ...opsWithNone.where((op) => op != 'NONE' && op.toLowerCase().contains(t)),
                                      ];
                                    },
                                    displayStringForOption: (op) => op == 'NONE' ? 'NONE (Optional)' : op,
                                    onSelected: (op) {
                                      setState(() {
                                        d.operatorCtrl.text = op;
                                        d.isDirty = true;
                                        d.missingFields.remove('operator');
                                      });
                                      FocusScope.of(context).requestFocus(d.frameFocus);
                                    },
                                    onChanged: (_) {
                                      final hadMissing = d.missingFields.remove('operator');
                                      if (!d.isDirty || hadMissing) {
                                        setState(() => d.isDirty = true);
                                      }
                                    },
                                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(d.frameFocus),
                                    decoration: InputDecoration(
                                      hintText: allowedOps.isEmpty ? 'No op assigned' : 'Operator',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: d.missingFields.contains('operator')
                                          ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                          : AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('operator') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('operator') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.frameCtrl,
                                colW(46),
                                d,
                                hint: 'Frame',
                                focusNode: d.frameFocus,
                                nextFocus: d.tBreakFocus,
                              ),
                              _cellInput(
                                d.tBreakCtrl,
                                colW(44),
                                d,
                                hint: '0',
                                numeric: true,
                                focusNode: d.tBreakFocus,
                                nextFocus: d.stitchFocus,
                              ),
                              _cellInput(
                                d.stitchCtrl,
                                colW(74),
                                d,
                                hint: '0',
                                numeric: true,
                                bold: true,
                                isWarning: isLowStitch || d.missingFields.contains('stitch'),
                                focusNode: d.stitchFocus,
                                nextFocus: d.designFocus,
                                fieldKey: 'stitch',
                              ),
                              // Design No. with live same-khata/machine rate auto-suggestion (no setState on typing)
                              SizedBox(
                                width: colW(60),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: TextField(
                                    controller: d.designCtrl,
                                    focusNode: d.designFocus,
                                    textInputAction: TextInputAction.done,
                                    onEditingComplete: () {},
                                    onChanged: (_) {
                                      d.isDirty = true;
                                      d.missingFields.remove('design');
                                      _autoFillFromDesign(d, provider, silentNoRebuild: true);
                                    },
                                    onSubmitted: (_) {
                                      _autoFillFromDesign(d, provider);
                                      FocusScope.of(context).requestFocus(d.embTimeFocus);
                                    },
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    decoration: InputDecoration(
                                      hintText: 'D.No',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: d.missingFields.contains('design')
                                          ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                          : AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6.5),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('design') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('design') ? AppTheme.dangerRed : AppTheme.border(context),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.embTimeCtrl,
                                colW(52),
                                d,
                                hint: '08:30',
                                focusNode: d.embTimeFocus,
                                nextFocus: d.itemFocus,
                                inputFormatters: [_TimeColonFormatter()],
                                onBeforeNextFocus: () => _normalizeTimeCtrl(d.embTimeCtrl),
                              ),
                              // Calc Mode Switch (OFF = Stitch, ON = Meter)
                              SizedBox(
                                width: colW(54),
                                child: Center(
                                  child: Tooltip(
                                    message: d.calculationMethod == ProductionRecord.methodRateMeter
                                        ? 'Active: Rate × Meter (Click to switch to Stitch)'
                                        : 'Active: Stitch Calc (Click to switch to Meter)',
                                    child: Transform.scale(
                                      scale: 0.68,
                                      child: Switch(
                                        value: d.calculationMethod == ProductionRecord.methodRateMeter,
                                        activeThumbColor: AppTheme.tealAccent,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        onChanged: (isMeter) {
                                          setState(() {
                                            d.calculationMethod = isMeter
                                                ? ProductionRecord.methodRateMeter
                                                : ProductionRecord.methodStitch;
                                            d.isDirty = true;
                                          });
                                          if (isMeter) {
                                            FocusScope.of(context).requestFocus(d.meterFocus);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Item selector from Settings.designItems (Placed after Calc; Optional, includes NONE)
                              SizedBox(
                                width: colW(62),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: AppAutocompleteField<String>(
                                    controller: d.itemCtrl,
                                    focusNode: d.itemFocus,
                                    style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    optionsBuilder: (q) {
                                      final sortedItems = List<String>.from(provider.settings.designItems)
                                        ..sort((a, b) => a.trim().toLowerCase().compareTo(b.trim().toLowerCase()));
                                      final allWithNone = <String>['NONE', ...sortedItems];
                                      final t = q.trim().toLowerCase();
                                      if (t.isEmpty || allWithNone.any((it) => it.toLowerCase() == t)) {
                                        return allWithNone;
                                      }
                                      return [
                                        'NONE',
                                        ...sortedItems.where((it) => it.toLowerCase().contains(t)),
                                      ];
                                    },
                                    displayStringForOption: (it) => it == 'NONE' ? 'None (Optional)' : it,
                                    onSelected: (it) {
                                      if (it.toUpperCase() == 'NONE') {
                                        setState(() {
                                          d.itemCtrl.clear();
                                          d.meterCtrl.clear();
                                          d.piecesCtrl.clear();
                                          d.calculationMethod = ProductionRecord.methodStitch;
                                          d.isDirty = true;
                                        });
                                        FocusScope.of(context).requestFocus(d.headsFocus);
                                        return;
                                      }
                                      setState(() {
                                        d.itemCtrl.text = it;
                                        d.isDirty = true;
                                      });
                                      _autoFillFromDesign(d, provider);
                                      FocusScope.of(context).requestFocus(
                                        d.calculationMethod == ProductionRecord.methodRateMeter
                                            ? d.meterFocus
                                            : d.headsFocus,
                                      );
                                    },
                                    onChanged: (val) {
                                      final clean = val.trim().toUpperCase();
                                      final shouldClear = clean.isEmpty || clean == 'NONE';
                                      final methodChanged = shouldClear && d.calculationMethod != ProductionRecord.methodStitch;
                                      if (shouldClear) {
                                        d.meterCtrl.clear();
                                        d.piecesCtrl.clear();
                                        d.calculationMethod = ProductionRecord.methodStitch;
                                      }
                                      if (!d.isDirty || methodChanged) {
                                        setState(() => d.isDirty = true);
                                      }
                                    },
                                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(
                                      d.calculationMethod == ProductionRecord.methodRateMeter
                                          ? d.meterFocus
                                          : d.headsFocus,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'None',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: AppTheme.surfaceSubtle(context),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide(color: AppTheme.border(context))),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: BorderSide(color: AppTheme.border(context))),
                                    ),
                                  ),
                                ),
                              ),
                              // Separate Meter column (enabled when Meter switch is ON or Item is selected)
                              SizedBox(
                                width: colW(54),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: TextField(
                                    controller: d.meterCtrl,
                                    focusNode: d.meterFocus,
                                    enabled: d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected,
                                    onChanged: (val) {
                                      final hadMissing = d.missingFields.remove('meter');
                                      final mVal = DecimalUtils.parse4(val);
                                      final nextMethod = mVal > 0
                                          ? ProductionRecord.methodRateMeter
                                          : (d.calculationMethod == ProductionRecord.methodRateMeter
                                              ? ProductionRecord.methodStitch
                                              : d.calculationMethod);
                                      final methodChanged = nextMethod != d.calculationMethod;
                                      d.calculationMethod = nextMethod;
                                      if (!d.isDirty || hadMissing || methodChanged) {
                                        setState(() => d.isDirty = true);
                                      }
                                    },
                                    textInputAction: TextInputAction.done,
                                    onEditingComplete: () {},
                                    onSubmitted: (_) => FocusScope.of(context).requestFocus(d.headsFocus),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: AppTheme.fontSmPlus,
                                      fontWeight: d.calculationMethod == ProductionRecord.methodRateMeter ? FontWeight.w700 : FontWeight.w500,
                                      color: (d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected)
                                          ? AppTheme.textPrimary(context)
                                          : AppTheme.textMuted(context),
                                    ),
                                    decoration: InputDecoration(
                                      hintText: (d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected) ? '0.0' : '-',
                                      hintStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                                      filled: true,
                                      fillColor: !(d.calculationMethod == ProductionRecord.methodRateMeter || d.hasItemSelected)
                                          ? AppTheme.surfaceSubtle(context).withValues(alpha: 0.4)
                                          : (d.missingFields.contains('meter')
                                              ? AppTheme.dangerRed.withValues(alpha: 0.10)
                                              : AppTheme.surfaceSubtle(context)),
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
                                      disabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(color: AppTheme.border(context).withValues(alpha: 0.45)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: BorderSide(
                                          color: d.missingFields.contains('meter')
                                              ? AppTheme.dangerRed
                                              : (d.calculationMethod == ProductionRecord.methodRateMeter
                                                  ? AppTheme.tealAccent
                                                  : AppTheme.border(context)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _cellInput(
                                d.headsCtrl,
                                colW(44),
                                d,
                                hint: '12',
                                numeric: true,
                                focusNode: d.headsFocus,
                                nextFocus: d.rateFocus,
                              ),
                              _cellInput(
                                d.rateCtrl,
                                colW(58),
                                d,
                                hint: '0.0000',
                                numeric: true,
                                isWarning: d.missingFields.contains('rate'),
                                focusNode: d.rateFocus,
                                nextFocus: d.notesFocus,
                                fieldKey: 'rate',
                              ),
                              SizedBox(
                                width: colW(94),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: AnimatedBuilder(
                                    animation: Listenable.merge([
                                      d.stitchCtrl,
                                      d.meterCtrl,
                                      d.headsCtrl,
                                      d.rateCtrl,
                                    ]),
                                    builder: (context, _) {
                                      final liveCalc = d.compute(provider);
                                      return Text(
                                        d.isBreakdown ? '₹0.00' : '₹${DecimalUtils.formatAmount(liveCalc.finalAmount)}',
                                        textAlign: TextAlign.right,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w800, color: AppTheme.successGreenDark),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: colW(32),
                                child: Checkbox(
                                  value: d.isBreakdown,
                                  activeColor: accent,
                                  onChanged: (v) => setState(() {
                                    d.isBreakdown = v ?? false;
                                    d.isDirty = true;
                                  }),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              SizedBox(
                                width: colW(32),
                                child: Tooltip(
                                  message: 'Sample entry (excluded from real production & operator ranking)',
                                  child: Checkbox(
                                    value: d.isSample,
                                    activeColor: AppTheme.amberAccent,
                                    onChanged: (v) => setState(() {
                                      d.isSample = v ?? false;
                                      d.isDirty = true;
                                    }),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: d.notesCtrl,
                                builder: (context, val, child) {
                                  final noteText = val.text.trim();
                                  return Tooltip(
                                    message: noteText.isNotEmpty
                                        ? 'Note (${d.machineNo} • ${d.shift}):\n$noteText'
                                        : '',
                                    waitDuration: const Duration(milliseconds: 120),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    margin: const EdgeInsets.symmetric(horizontal: 16),
                                    textStyle: const TextStyle(
                                      fontSize: AppTheme.fontMdPlus,
                                      color: Colors.white,
                                      height: 1.35,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.darkNavy,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: accent.withValues(alpha: 0.65)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.35),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: child!,
                                  );
                                },
                                child: KeyedSubtree(
                                  key: d.notesFieldKey,
                                  child: _cellInput(
                                    d.notesCtrl,
                                    colW(88),
                                    d,
                                    hint: 'Notes',
                                    focusNode: d.notesFocus,
                                    nextFocus: d.saveBtnFocus,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: colW(118),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        focusNode: d.saveBtnFocus,
                                        onPressed: () => _saveRow(d, provider),
                                        style: ButtonStyle(
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          backgroundColor: WidgetStatePropertyAll(
                                            d.existingId == null
                                                ? AppTheme.successGreen
                                                : (d.isDirty ? AppTheme.amberAccent : highlight),
                                          ),
                                          foregroundColor: const WidgetStatePropertyAll(Colors.white),
                                          padding: const WidgetStatePropertyAll(
                                            EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                          ),
                                          minimumSize: const WidgetStatePropertyAll(Size(42, 28)),
                                          shape: WidgetStatePropertyAll(
                                            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                          ),
                                          side: WidgetStateProperty.resolveWith((states) {
                                            if (states.contains(WidgetState.focused)) {
                                              return const BorderSide(color: Colors.white, width: 2.0);
                                            }
                                            return BorderSide.none;
                                          }),
                                        ),
                                        child: Text(
                                          d.existingId == null ? 'Save' : (d.isDirty ? 'Update*' : 'Update'),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                    if (d.existingId != null && d.isEditingSaved)
                                      ExcludeFocus(
                                        child: IconButton(
                                          tooltip: 'Cancel Edit',
                                          icon: Icon(Icons.close_rounded, size: 14, color: AppTheme.textMuted(context)),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 28),
                                          onPressed: () => setState(() {
                                            d.isEditingSaved = false;
                                            d.isDirty = false;
                                            _lastSyncSignature = '';
                                          }),
                                        ),
                                      )
                                    else if (d.shift.toLowerCase() == 'day')
                                      ExcludeFocus(
                                        child: IconButton(
                                          tooltip: 'Copy D.No, Item, Time, Heads & Rate to Night row',
                                          icon: Icon(Icons.nightlight_round, size: 13, color: accent),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(minWidth: 22, minHeight: 28),
                                          onPressed: () => _copyDayToNight(d, provider),
                                        ),
                                      )
                                    else
                                      const SizedBox(width: 22),
                                    const SizedBox(width: 2),
                                    IconButton(
                                      focusNode: d.deleteBtnFocus,
                                      tooltip: d.existingId == null ? 'Delete Row' : 'Delete Record',
                                      icon: const Icon(Icons.delete_outline_rounded, size: 15, color: Colors.redAccent),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
                                      style: ButtonStyle(
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        backgroundColor: WidgetStatePropertyAll(
                                          Colors.redAccent.withValues(alpha: 0.10),
                                        ),
                                        shape: WidgetStatePropertyAll(
                                          RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        ),
                                        side: WidgetStateProperty.resolveWith((states) {
                                          if (states.contains(WidgetState.focused)) {
                                            return const BorderSide(color: Colors.redAccent, width: 1.8);
                                          }
                                          return BorderSide(color: Colors.redAccent.withValues(alpha: 0.30));
                                        }),
                                      ),
                                      onPressed: () => _deleteRow(d, provider),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        );
                      }),
                              ],
                            ),
                          ),
                        ),
                      if (_totalMatchingSavedCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.tableHeaderBg(context),
                            border: Border(top: BorderSide(color: AppTheme.border(context))),
                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(11)),
                          ),
                          child: TablePaginationBar(
                            currentPage: _currentPage,
                            totalPages: _rowsPerPage <= 0
                                ? 1
                                : ((_totalMatchingSavedCount - 1) ~/ _rowsPerPage) + 1,
                            totalItems: _totalMatchingSavedCount,
                            rowsPerPage: _rowsPerPage,
                            rowsPerPageOptions: const [25, 50, 100, -1],
                            isDark: isDark,
                            accentColor: accent,
                            onPageChanged: (page) => setState(() {
                              _currentPage = page;
                              _lastSyncSignature = '';
                            }),
                            onRowsPerPageChanged: (rows) => setState(() {
                              _rowsPerPage = rows;
                              _currentPage = 1;
                              _lastSyncSignature = '';
                            }),
                          ),
                        ),
                    ],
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
            if (_showFilterSidebar)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _showFilterSidebar = false),
                  child: Container(color: Colors.black.withValues(alpha: 0.16)),
                ),
              ),
            if (_showFilterSidebar)
              Positioned(
                top: 0,
                right: 0,
                bottom: 0,
                width: 292,
                child: Material(
                  elevation: 16,
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.transparent,
                  child: SingleChildScrollView(
                    child: _buildRightFilterSidebar(
                      context,
                      provider,
                      khatas,
                      availableMonths,
                      machineOpts,
                      accent,
                      highlight,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _updateState(VoidCallback fn) => setState(fn);
}
