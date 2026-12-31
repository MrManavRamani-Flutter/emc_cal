part of 'production_provider.dart';

extension ProductionProviderRecords on ProductionProvider {
  void setRowsPerPage(int count) {
    _rowsPerPage = count <= 0 ? -1 : count.clamp(5, 500);
    _currentPage = 1;
    _notify();
  }

  /// Finds the most recent production record for [designNo] (with rate > 0),
  /// prioritizing [accountName] + [machineNo], then [accountName], and [itemType].
  ProductionRecord? latestRecordForDesign(
    String designNo, {
    String? accountName,
    String? machineNo,
    String? itemType,
  }) {
    final q = designNo.trim().toUpperCase();
    if (q.isEmpty || q == 'OFF' || q == 'BANDH' || q == 'MTR' || q == 'PCS') {
      return null;
    }
    final matches = _records
        .where((r) => r.designNo.trim().toUpperCase() == q && r.rate > 0)
        .toList();
    if (matches.isEmpty) return null;

    matches.sort((a, b) {
      final dCmp = b.date.compareTo(a.date);
      if (dCmp != 0) return dCmp;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });

    final itemNorm = (itemType ?? '').trim().toUpperCase();
    List<ProductionRecord> pool = matches;
    if (itemNorm.isNotEmpty) {
      final exactItem = matches.where((r) => r.itemType.trim().toUpperCase() == itemNorm).toList();
      if (exactItem.isNotEmpty) {
        pool = exactItem;
      } else {
        // Do not mix rates from a different itemType (e.g., TOP rate into SLEEV);
        // only fall back to legacy records that had no itemType.
        final untyped = matches.where((r) => r.itemType.trim().isEmpty).toList();
        if (untyped.isEmpty) return null;
        pool = untyped;
      }
    }

    final hasAcc = accountName != null && accountName.trim().isNotEmpty && accountName != 'All Accounts';
    final accNorm = (accountName ?? '').trim().toLowerCase();
    final machNorm = (machineNo ?? '').trim().toUpperCase();

    if (hasAcc && machNorm.isNotEmpty) {
      final sameAccAndMach = pool
          .where((r) =>
              r.accountName.trim().toLowerCase() == accNorm &&
              r.machineNo.trim().toUpperCase() == machNorm)
          .firstOrNull;
      if (sameAccAndMach != null) return sameAccAndMach;
    }

    if (hasAcc) {
      final sameAcc = pool.where((r) => r.accountName.trim().toLowerCase() == accNorm).firstOrNull;
      if (sameAcc != null) return sameAcc;
    }
    return pool.first;
  }

  /// Returns distinct previously entered Design Nos (with latest record) for autocomplete.
  List<ProductionRecord> designSuggestions({String? accountName}) {
    final Map<String, ProductionRecord> bestByDesign = {};
    final sorted = List<ProductionRecord>.from(_records)
      ..sort((a, b) {
        final dCmp = b.date.compareTo(a.date);
        if (dCmp != 0) return dCmp;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
    final accNorm = (accountName ?? '').trim().toLowerCase();
    for (final r in sorted) {
      final key = r.designNo.trim().toUpperCase();
      if (key.isEmpty || key == 'OFF' || key == 'BANDH' || key == 'MTR' || key == 'PCS') continue;
      if (!bestByDesign.containsKey(key)) {
        bestByDesign[key] = r;
      } else if (accNorm.isNotEmpty &&
          bestByDesign[key]!.accountName.trim().toLowerCase() != accNorm &&
          r.accountName.trim().toLowerCase() == accNorm &&
          r.rate > 0) {
        bestByDesign[key] = r;
      }
    }
    return bestByDesign.values.toList();
  }

  // Filtered Records List
  List<ProductionRecord> get filteredRecords {
    if (_records.isEmpty) return [];

    final list = _records.where((record) {
      // Machine filter
      if (!ProductionProvider.matchesMachineFilter(record, _selectedMachineFilter)) {
        return false;
      }

      // Shift filter
      if (_selectedShiftFilter != 'All' &&
          record.shift.toLowerCase() != _selectedShiftFilter.toLowerCase()) {
        return false;
      }

      // Account filter
      if (_selectedAccountFilter != 'All Accounts' &&
          record.accountName != _selectedAccountFilter) {
        return false;
      }

      // Date filter
      if (_fromDate != null) {
        final start = DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
        if (record.date.isBefore(start)) return false;
      }
      if (_toDate != null) {
        final end = DateTime(_toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59);
        if (record.date.isAfter(end)) return false;
      }

      // Search Query
      if (_searchQuery.isNotEmpty) {
        final matchDesign = record.designNo.toLowerCase().contains(_searchQuery);
        final matchMachine = record.machineNo.toLowerCase().contains(_searchQuery);
        final matchOperator = record.operatorName.toLowerCase().contains(_searchQuery);
        final matchNotes = record.notes.toLowerCase().contains(_searchQuery);
        final matchAccount = record.accountName.toLowerCase().contains(_searchQuery);
        final matchShift = record.shift.toLowerCase().contains(_searchQuery);
        if (!matchDesign && !matchMachine && !matchOperator && !matchNotes && !matchAccount && !matchShift) return false;
      }

      return true;
    }).toList();

    list.sort((a, b) {
      int cmp = 0;
      switch (_sortColumn) {
        case 'date':
          cmp = a.date.compareTo(b.date);
          break;
        case 'category':
          cmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
          break;
        case 'designNo':
          cmp = a.designNo.toLowerCase().compareTo(b.designNo.toLowerCase());
          break;
        case 'machineNo':
          cmp = a.machineNo.toLowerCase().compareTo(b.machineNo.toLowerCase());
          break;
        case 'totalStitch':
          cmp = a.totalStitch.compareTo(b.totalStitch);
          break;
        case 'finalStitch':
          cmp = a.finalStitch.compareTo(b.finalStitch);
          break;
        case 'rate':
          cmp = a.rate.compareTo(b.rate);
          break;
        case 'amount':
          cmp = a.amount.compareTo(b.amount);
          break;
        case 'finalAmount':
          cmp = a.finalAmount.compareTo(b.finalAmount);
          break;
        default:
          cmp = a.date.compareTo(b.date);
      }
      if (cmp == 0) {
        cmp = (a.id ?? 0).compareTo(b.id ?? 0);
      }
      return _sortAscending ? cmp : -cmp;
    });

    return list;
  }

  // Paginated records with strict bounds safety
  List<ProductionRecord> get paginatedRecords {
    final list = filteredRecords;
    if (list.isEmpty) return [];

    if (_rowsPerPage <= 0) {
      return list; // "Show All" selected
    }

    final validPage = _currentPage.clamp(1, max(1, totalPages)).toInt();
    final startIndex = (validPage - 1) * _rowsPerPage;
    if (startIndex >= list.length) {
      return [];
    }
    final endIndex = (startIndex + _rowsPerPage).clamp(0, list.length).toInt();
    return list.sublist(startIndex, endIndex);
  }

  int get totalPages {
    final count = filteredRecords.length;
    if (count == 0) return 1;
    if (_rowsPerPage <= 0) return 1; // "Show All" has 1 page
    return (count / _rowsPerPage).ceil();
  }

  // Cached O(1) All-Over Summary (recomputes only when _recordsVersion changes)
  ProductionAllOverSummary get allOverSummary {
    if (_cachedAllOverSummary != null && _cachedAllOverSummaryVersion == _recordsVersion) {
      return _cachedAllOverSummary!;
    }
    int totalStitches = 0;
    double totalMeter = 0;
    int totalPieces = 0;
    double totalAmount = 0;
    double totalBaseAmount = 0;
    int dayBatches = 0;
    int dayStitches = 0;
    double dayAmount = 0;
    int nightBatches = 0;
    int nightStitches = 0;
    double nightAmount = 0;
    double stitchRateSum = 0;
    int stitchRateCount = 0;
    int realBatches = 0;
    int sampleBatches = 0;
    int sampleStitches = 0;
    double sampleAmount = 0;

    for (final r in _records) {
      if (r.isSample) {
        sampleBatches++;
        sampleStitches += r.totalStitch;
        sampleAmount += r.finalAmount;
        continue;
      }
      realBatches++;
      totalStitches += r.totalStitch;
      totalMeter += r.meter;
      totalPieces += r.pieces;
      totalAmount += r.finalAmount;
      totalBaseAmount += r.amount;
      final s = r.shift.toLowerCase();
      if (s == 'day') {
        dayBatches++;
        dayStitches += r.totalStitch;
        dayAmount += r.finalAmount;
      } else if (s == 'night') {
        nightBatches++;
        nightStitches += r.totalStitch;
        nightAmount += r.finalAmount;
      }
      if (!r.isCustomCalcMethod && r.rate > 0) {
        stitchRateSum += r.rate;
        stitchRateCount++;
      }
    }

    _cachedAllOverSummary = ProductionAllOverSummary(
      totalBatches: realBatches,
      totalStitches: totalStitches,
      totalMeter: totalMeter,
      totalPieces: totalPieces,
      totalAmount: totalAmount,
      totalBaseAmount: totalBaseAmount,
      dayBatches: dayBatches,
      dayStitches: dayStitches,
      dayAmount: dayAmount,
      nightBatches: nightBatches,
      nightStitches: nightStitches,
      nightAmount: nightAmount,
      stitchRateSum: stitchRateSum,
      stitchRateCount: stitchRateCount,
      sampleBatches: sampleBatches,
      sampleStitches: sampleStitches,
      sampleAmount: sampleAmount,
    );
    _cachedAllOverSummaryVersion = _recordsVersion;
    return _cachedAllOverSummary!;
  }

  // Summary Metrics (Sample entries excluded from real production totals)
  int get totalEntriesCount => _records.where((r) => !r.isSample).length;

  int get grandTotalStitch => allOverSummary.totalStitches;

  double get grandTotalAmount => allOverSummary.totalBaseAmount;

  double get grandFinalAmount => allOverSummary.totalAmount;

  // Filtered Summary Metrics (Sample entries excluded)
  int get filteredTotalStitch {
    return filteredRecords.where((r) => !r.isSample).fold(0, (sum, r) => sum + r.totalStitch);
  }

  double get filteredTotalAmount {
    return filteredRecords.where((r) => !r.isSample).fold(0.0, (sum, r) => sum + r.amount);
  }

  double get filteredFinalAmount {
    return filteredRecords.where((r) => !r.isSample).fold(0.0, (sum, r) => sum + r.finalAmount);
  }

  // Machine-wise Totals Breakdown (Sample entries excluded)
  List<MachineSummary> get machineSummaries {
    final Map<String, List<ProductionRecord>> grouped = {};

    for (final machine in _machines) {
      grouped[machine.machineNo] = [];
    }

    for (final record in filteredRecords) {
      if (record.isSample) continue;
      grouped.putIfAbsent(record.machineNo, () => []).add(record);
    }

    final List<MachineSummary> list = [];
    final sortedKeys = grouped.keys.toList()..sort();

    for (final machineNo in sortedKeys) {
      final entries = grouped[machineNo]!;
      final totalStitch = entries.fold(0, (sum, r) => sum + r.totalStitch);
      final totalAmount = entries.fold(0.0, (sum, r) => sum + r.amount);
      final finalAmount = entries.fold(0.0, (sum, r) => sum + r.finalAmount);

      list.add(MachineSummary(
        machineNo: machineNo,
        totalEntries: entries.length,
        totalStitch: totalStitch,
        totalAmount: totalAmount,
        finalAmount: finalAmount,
      ));
    }

    return list;
  }

  // Daily Chart Stats (e.g. for last 7 distinct production dates)
  List<DailyChartStat> get chartStats {
    if (_records.isEmpty) return [];

    final Map<String, List<ProductionRecord>> byDate = {};
    for (final r in _records) {
      if (r.isSample) continue;
      final key = DateFormat('yyyy-MM-dd').format(r.date);
      byDate.putIfAbsent(key, () => []).add(r);
    }

    final sortedDates = byDate.keys.toList()..sort();
    // Take recent 7 dates
    final recentKeys = sortedDates.length > 7
        ? sortedDates.sublist(sortedDates.length - 7)
        : sortedDates;

    return recentKeys.map((k) {
      final items = byDate[k]!;
      final date = DateTime.parse(k);
      final tAmount = items.fold(0.0, (s, r) => s + r.amount);
      final fAmount = items.fold(0.0, (s, r) => s + r.finalAmount);
      return DailyChartStat(
        dateLabel: DateFormat('dd MMM').format(date),
        date: date,
        totalAmount: tAmount,
        finalAmount: fAmount,
      );
    }).toList();
  }

  // Trend Analysis Engine (+ / - Day to Day, Weekly, Monthly, Yearly, with Account Filter)
  TrendSummary getTrendSummary(TrendPeriod period, [String? accountName]) {
    final effectiveRecords = (accountName != null && accountName != 'All' && accountName.isNotEmpty)
        ? _records.where((r) => !r.isSample && r.accountName == accountName).toList()
        : _records.where((r) => !r.isSample).toList();

    if (effectiveRecords.isEmpty) {
      return TrendSummary(
        period: period,
        currentAmount: 0.0,
        previousAmount: 0.0,
        diffAmount: 0.0,
        percentDiff: 0.0,
        isPositive: true,
        totalStitch: 0,
        entryCount: 0,
        points: const [],
      );
    }

    final Map<String, List<ProductionRecord>> groups = {};
    final Map<String, DateTime> groupDate = {};

    for (final r in effectiveRecords) {
      String key;
      DateTime dKey;
      switch (period) {
        case TrendPeriod.day:
          key = DateFormat('yyyy-MM-dd').format(r.date);
          dKey = DateTime(r.date.year, r.date.month, r.date.day);
          break;
        case TrendPeriod.week:
          // Week starting Monday
          final monday = r.date.subtract(Duration(days: r.date.weekday - 1));
          key = DateFormat('yyyy-MM-dd').format(monday);
          dKey = DateTime(monday.year, monday.month, monday.day);
          break;
        case TrendPeriod.month:
          key = DateFormat('yyyy-MM').format(r.date);
          dKey = DateTime(r.date.year, r.date.month, 1);
          break;
        case TrendPeriod.year:
          key = DateFormat('yyyy').format(r.date);
          dKey = DateTime(r.date.year, 1, 1);
          break;
      }
      groups.putIfAbsent(key, () => []).add(r);
      groupDate[key] = dKey;
    }

    final sortedKeys = groups.keys.toList()..sort();
    final int maxPoints = switch (period) {
      TrendPeriod.day => 10,
      TrendPeriod.week => 8,
      TrendPeriod.month => 12,
      TrendPeriod.year => 5,
    };

    final displayKeys = sortedKeys.length > maxPoints
        ? sortedKeys.sublist(sortedKeys.length - maxPoints)
        : sortedKeys;

    final List<TrendDataPoint> points = [];
    double prevAmount = 0.0;

    for (int i = 0; i < displayKeys.length; i++) {
      final k = displayKeys[i];
      final items = groups[k]!;
      final d = groupDate[k]!;
      final amount = items.fold(0.0, (s, r) => s + r.finalAmount);
      final totalStitch = items.fold(0, (s, r) => s + r.totalStitch);
      final rawAmount = items.fold(0.0, (s, r) => s + r.amount);

      String label;
      switch (period) {
        case TrendPeriod.day:
          label = DateFormat('dd MMM').format(d);
          break;
        case TrendPeriod.week:
          label = 'Wk ${DateFormat('ww').format(d)}';
          break;
        case TrendPeriod.month:
          label = DateFormat('MMM yy').format(d);
          break;
        case TrendPeriod.year:
          label = DateFormat('yyyy').format(d);
          break;
      }

      final changeAmount = i > 0 ? (amount - prevAmount) : 0.0;
      final percentChange = (i > 0 && prevAmount > 0)
          ? ((changeAmount / prevAmount) * 100)
          : 0.0;
      final isPos = i == 0 || changeAmount >= 0;

      points.add(TrendDataPoint(
        label: label,
        date: d,
        amount: rawAmount,
        finalAmount: amount,
        totalStitch: totalStitch,
        entryCount: items.length,
        changeAmount: changeAmount,
        percentChange: percentChange,
        isPositive: isPos,
      ));

      prevAmount = amount;
    }

    final totalStitch = effectiveRecords.fold(0, (s, r) => s + r.totalStitch);
    final currentAmount = points.isNotEmpty ? points.last.finalAmount : 0.0;
    final previousAmount = points.length >= 2 ? points[points.length - 2].finalAmount : 0.0;
    final diffAmount = points.length >= 2 ? (currentAmount - previousAmount) : 0.0;
    final percentDiff = (previousAmount > 0) ? ((diffAmount / previousAmount) * 100) : 0.0;
    final isPositive = points.length >= 2 ? (diffAmount >= 0) : true;

    return TrendSummary(
      period: period,
      currentAmount: currentAmount,
      previousAmount: previousAmount,
      diffAmount: diffAmount,
      percentDiff: percentDiff,
      isPositive: isPositive,
      totalStitch: totalStitch,
      entryCount: effectiveRecords.length,
      points: points,
    );
  }

  // Live Auto-Refresh
  Future<void> refreshData({bool silent = true}) async {
    try {
      final newRecords = await _db.getRecords();
      final newMachines = await _db.getMachines();
      final newAccounts = await _db.getAccounts();
      final newSettings = await _db.getSettings();
      _records = newRecords;
      _markRecordsChanged();
      _machines = newMachines;
      _accounts = newAccounts;
      _settings = newSettings;
      _syncSelectedRecord();
      _notify();
    } catch (e) {
      if (!silent) {
        _errorMessage = 'Refresh failed: $e';
        _notify();
      }
    }
  }

  // Strict Validation Helpers
  ProductionRecord? findDuplicateEntry({
    required DateTime date,
    required String shift,
    required String operatorName,
    required String designNo,
    int? excludeId,
  }) {
    final op = operatorName.trim().toLowerCase();
    final design = designNo.trim().toLowerCase();
    if (op.isEmpty || op == 'none' || design.isEmpty) return null;
    for (final r in _records) {
      if (excludeId != null && r.id == excludeId) continue;
      if (r.date.year == date.year &&
          r.date.month == date.month &&
          r.date.day == date.day &&
          r.shift.toLowerCase() == shift.toLowerCase() &&
          r.operatorName.trim().toLowerCase() == op &&
          r.designNo.trim().toLowerCase() == design) {
        return r;
      }
    }
    return null;
  }

  /// Returns an existing record when Thread Break + Total Stitch + Frame
  /// are all identical (to catch duplicate slip submissions from operators).
  ProductionRecord? findSameWorkDuplicate({
    required int threadBreakingCount,
    required int totalStitch,
    required String frame,
    int? excludeId,
  }) {
    final f = frame.trim().toLowerCase();
    if (totalStitch <= 0 || f.isEmpty) return null;
    for (final r in _records) {
      if (excludeId != null && r.id == excludeId) continue;
      if (r.totalStitch == totalStitch &&
          r.threadBreakingCount == threadBreakingCount &&
          r.frame.trim().toLowerCase() == f) {
        return r;
      }
    }
    return null;
  }

  // CRUD Operations - Records
  Future<void> addRecord({
    required DateTime date,
    DateTime? createdAt,
    required String designNo,
    required String machineNo,
    required int totalStitch,
    required double rate,
    required int heads,
    String notes = '',
    String accountName = '250 Area',
    String shift = 'Day',
    String operatorName = '',
    String frame = '',
    int threadBreakingCount = 0,
    String embDesignTime = '00:00',
    String calculationMethod = ProductionRecord.methodStitch,
    double meter = 0.0,
    int pieces = 0,
    String itemType = '',
    bool isSample = false,
  }) async {
    final calc = CalculationEngine.calculate(
      totalStitch: totalStitch,
      rate: rate,
      heads: heads,
      stitchDivider: _settings.stitchDivider,
      formulaMode: _settings.stitchFormulaMode,
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
    );

    final record = ProductionRecord(
      date: date,
      createdAt: createdAt ?? DateTime.now(),
      designNo: designNo.trim().toUpperCase(),
      machineNo: machineNo.trim(),
      totalStitch: totalStitch,
      finalStitch: calc.finalStitch,
      rate: rate,
      amount: calc.amount,
      heads: heads,
      finalAmount: calc.finalAmount,
      notes: notes.trim(),
      accountName: accountName,
      shift: shift,
      operatorName: operatorName.trim(),
      frame: frame.trim(),
      threadBreakingCount: threadBreakingCount,
      embDesignTime: embDesignTime.trim().isEmpty ? '00:00' : embDesignTime.trim(),
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
      itemType: itemType.trim().toUpperCase(),
      isSample: isSample,
    );

    final id = await _db.insertRecord(record);
    final savedRecord = record.copyWith(id: id);
    _records.insert(0, savedRecord);
    _markRecordsChanged();
    _dashboardSelectedRecord = savedRecord;
    _entrySelectedRecord = savedRecord;
    _lastEntryAccountName = accountName;
    _lastEntryDate = DateTime(date.year, date.month, date.day);
    _lastEntryShift = shift;
    _notify();
    await logActivity(
      action: 'ADD',
      module: 'Production',
      title: '$machineNo ($shift) • $accountName',
      details: 'Date: ${DateFormat('dd-MM-yyyy').format(date)} | D.No: ${record.designNo} | Stitch: $totalStitch | Amt: ${calc.finalAmount.toStringAsFixed(2)}',
    );
  }

  Future<void> logActivity({
    required String action,
    required String module,
    required String title,
    String details = '',
  }) async {
    try {
      final entry = ActivityLogModel(
        timestamp: DateTime.now(),
        action: action,
        module: module,
        title: title,
        details: details,
      );
      final id = await _db.insertActivityLog(entry);
      _activityLogs.insert(0, ActivityLogModel(
        id: id,
        timestamp: entry.timestamp,
        action: entry.action,
        module: entry.module,
        title: entry.title,
        details: entry.details,
      ));
      final cutoff = DateTime.now().subtract(const Duration(days: 2));
      _activityLogs.removeWhere((a) => a.timestamp.isBefore(cutoff));
      if (_activityLogs.length > 500) {
        _activityLogs = _activityLogs.sublist(0, 500);
      }
      _notify();
    } catch (e) {
      debugPrint('ProductionProvider: failed logging activity: $e');
    }
  }

  Future<void> clearActivityLogs() async {
    try {
      await _db.clearActivityLogs();
      _activityLogs.clear();
      _notify();
    } catch (e) {
      debugPrint('ProductionProvider: failed clearing activity logs: $e');
    }
  }

  Future<void> addBatchRecords(List<ProductionRecord> records) async {
    if (records.isEmpty) return;
    await _db.insertRecordsBatch(records);
    // Reload records from db
    await refreshData(silent: true);
    if (records.isNotEmpty) {
      _dashboardSelectedRecord = _records.isNotEmpty ? _records.first : null;
      _entrySelectedRecord = _records.isNotEmpty ? _records.first : null;
    }
    _notify();
    await logActivity(
      action: 'ADD',
      module: 'Batch Matrix',
      title: 'Added ${records.length} Batch Entries',
      details: '${records.first.accountName} • Date: ${DateFormat('dd-MM-yyyy').format(records.first.date)}',
    );
  }

  Future<void> updateRecord({
    required int id,
    required DateTime date,
    DateTime? createdAt,
    required String designNo,
    required String machineNo,
    required int totalStitch,
    required double rate,
    required int heads,
    String notes = '',
    String accountName = '250 Area',
    String shift = 'Day',
    String operatorName = '',
    String frame = '',
    int threadBreakingCount = 0,
    String embDesignTime = '00:00',
    String calculationMethod = ProductionRecord.methodStitch,
    double meter = 0.0,
    int pieces = 0,
    String itemType = '',
    bool isSample = false,
  }) async {
    final existing = _records.where((r) => r.id == id).firstOrNull;
    final calc = CalculationEngine.calculate(
      totalStitch: totalStitch,
      rate: rate,
      heads: heads,
      stitchDivider: _settings.stitchDivider,
      formulaMode: _settings.stitchFormulaMode,
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
    );

    final record = ProductionRecord(
      id: id,
      date: date,
      createdAt: createdAt ?? existing?.createdAt ?? DateTime.now(),
      designNo: designNo.trim().toUpperCase(),
      machineNo: machineNo.trim(),
      totalStitch: totalStitch,
      finalStitch: calc.finalStitch,
      rate: rate,
      amount: calc.amount,
      heads: heads,
      finalAmount: calc.finalAmount,
      notes: notes.trim(),
      accountName: accountName,
      shift: shift,
      operatorName: operatorName.trim(),
      frame: frame.trim(),
      threadBreakingCount: threadBreakingCount,
      embDesignTime: embDesignTime.trim().isEmpty ? '00:00' : embDesignTime.trim(),
      calculationMethod: calculationMethod,
      meter: meter,
      pieces: pieces,
      itemType: itemType.trim().toUpperCase(),
      isSample: isSample,
    );

    await _db.updateRecord(record);
    final index = _records.indexWhere((r) => r.id == id);
    if (index != -1) {
      _records[index] = record;
      _markRecordsChanged();
      if (_dashboardSelectedRecord?.id == id) {
        _dashboardSelectedRecord = record;
      }
      if (_entrySelectedRecord?.id == id) {
        _entrySelectedRecord = record;
      }
      _notify();
    }
    await logActivity(
      action: 'UPDATE',
      module: 'Production',
      title: 'Updated #PR-$id ($machineNo • $shift)',
      details: 'Date: ${DateFormat('dd-MM-yyyy').format(date)} | D.No: ${record.designNo} | Stitch: $totalStitch | Amt: ${calc.finalAmount.toStringAsFixed(2)}',
    );
  }

  Future<void> updateRecordDirect(ProductionRecord record) async {
    if (record.id == null) return;

    final calc = CalculationEngine.calculate(
      totalStitch: record.totalStitch,
      rate: record.rate,
      heads: record.heads,
      stitchDivider: _settings.stitchDivider,
      formulaMode: _settings.stitchFormulaMode,
      calculationMethod: record.calculationMethod,
      meter: record.meter,
      pieces: record.pieces,
    );

    final updated = record.copyWith(
      finalStitch: calc.finalStitch,
      amount: calc.amount,
      finalAmount: calc.finalAmount,
    );

    await _db.updateRecord(updated);
    final index = _records.indexWhere((r) => r.id == updated.id);
    if (index != -1) {
      _records[index] = updated;
      _markRecordsChanged();
      if (_dashboardSelectedRecord?.id == updated.id) {
        _dashboardSelectedRecord = updated;
      }
      if (_entrySelectedRecord?.id == updated.id) {
        _entrySelectedRecord = updated;
      }
      _notify();
    }
  }

  Future<void> deleteRecord(int id) async {
    if (DatabaseHelper.instance.isReadOnlyMode) return;
    final toDelete = _records.where((r) => r.id == id).toList();
    if (toDelete.isNotEmpty) {
      final rec = toDelete.first;
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'production_record',
        recordTitle: 'Design: ${rec.designNo} (${rec.machineNo})',
        recordSubtitle: 'Date: ${DateFormat('dd-MM-yyyy').format(rec.date)} | Shift: ${rec.shift} | Khata: ${rec.accountName} | ₹${rec.finalAmount.toStringAsFixed(2)} | Stitches: ${rec.totalStitch}',
        originalId: rec.id,
        originalData: jsonEncode(rec.toMap()),
        deletedAt: DateTime.now(),
      ));
    }

    await _db.deleteRecord(id);
    _records.removeWhere((r) => r.id == id);
    _markRecordsChanged();
    _selectedIds.remove(id);
    if (_dashboardSelectedRecord?.id == id) {
      _dashboardSelectedRecord = null;
    }
    if (_entrySelectedRecord?.id == id) {
      _entrySelectedRecord = null;
    }
    _deletedRecords = await _db.getDeletedRecords();
    _notify();
    if (toDelete.isNotEmpty) {
      final rec = toDelete.first;
      await logActivity(
        action: 'DELETE',
        module: 'Production',
        title: 'Deleted ${rec.machineNo} (${rec.shift}) • ${rec.designNo}',
        details: 'Moved #PR-$id to Recycle Bin | Date: ${DateFormat('dd-MM-yyyy').format(rec.date)} | Stitch: ${rec.totalStitch}',
      );
    }
  }

  Future<void> deleteSelectedRecords() async {
    if (_selectedIds.isEmpty) return;
    final toDelete = _records.where((r) => r.id != null && _selectedIds.contains(r.id!)).toList();
    for (final rec in toDelete) {
      await _db.insertDeletedRecord(DeletedRecordItem(
        recordType: 'production_record',
        recordTitle: 'Design: ${rec.designNo} (${rec.machineNo})',
        recordSubtitle: 'Date: ${DateFormat('dd-MM-yyyy').format(rec.date)} | Shift: ${rec.shift} | Khata: ${rec.accountName} | ₹${rec.finalAmount.toStringAsFixed(2)} | Stitches: ${rec.totalStitch}',
        originalId: rec.id,
        originalData: jsonEncode(rec.toMap()),
        deletedAt: DateTime.now(),
      ));
    }

    await _db.deleteRecordsBatch(_selectedIds.toList());
    _records.removeWhere((r) => r.id != null && _selectedIds.contains(r.id!));
    _markRecordsChanged();
    if (_dashboardSelectedRecord != null && _selectedIds.contains(_dashboardSelectedRecord!.id)) {
      _dashboardSelectedRecord = null;
    }
    if (_entrySelectedRecord != null && _selectedIds.contains(_entrySelectedRecord!.id)) {
      _entrySelectedRecord = null;
    }
    _selectedIds.clear();
    _deletedRecords = await _db.getDeletedRecords();
    _notify();
  }

  // CRUD Operations - Machines
  Future<void> addMachine(MachineModel machine) async {
    final id = await _db.insertMachine(machine);
    _machines.add(machine.copyWith(id: id));
    _machines.sort((a, b) {
      final accCmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
      if (accCmp != 0) return accCmp;
      return a.machineNo.compareTo(b.machineNo);
    });
    _notify();
    await logActivity(
      action: 'ADD',
      module: 'Master',
      title: 'Added Machine ${machine.machineNo} (${machine.accountName.isEmpty ? 'All Khatas' : machine.accountName})',
      details: 'Heads: ${machine.headCapacity}${machine.defaultOperator.isNotEmpty ? ' | Op: ${machine.defaultOperator}' : ''}',
    );
  }

  Future<int> seedKhataMachinesForAllAccounts({
    bool replaceLegacyShared = false,
    bool silent = false,
  }) async {
    int created = 0;
    final baseTemplates = _machines.where((m) => m.accountName.trim().isEmpty).toList();
    final templateList = baseTemplates.isNotEmpty
        ? baseTemplates
        : List.generate(8, (i) {
            final no = 'M-${(i + 1).toString().padLeft(2, '0')}';
            return MachineModel(machineNo: no, name: '$no (12 Head)', headCapacity: 12);
          });

    for (final acc in _accounts) {
      for (final tmpl in templateList) {
        final exists = _machines.any(
          (m) =>
              m.machineNo.toUpperCase() == tmpl.machineNo.toUpperCase() &&
              m.accountName.trim().toLowerCase() == acc.name.trim().toLowerCase(),
        );
        if (!exists) {
          final newM = MachineModel(
            machineNo: tmpl.machineNo,
            name: tmpl.name,
            headCapacity: tmpl.headCapacity,
            isActive: tmpl.isActive,
            notes: tmpl.notes,
            accountName: acc.name,
            defaultOperator: tmpl.defaultOperator,
          );
          final id = await _db.insertMachine(newM);
          _machines.add(newM.copyWith(id: id));
          created++;
        }
      }
    }

    if (replaceLegacyShared && baseTemplates.isNotEmpty && created > 0) {
      for (final oldM in baseTemplates) {
        if (oldM.id != null) {
          await _db.deleteMachine(oldM.id!);
          _machines.removeWhere((m) => m.id == oldM.id);
        }
      }
    }

    _machines.sort((a, b) {
      final accCmp = a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase());
      if (accCmp != 0) return accCmp;
      return a.machineNo.compareTo(b.machineNo);
    });
    if (!silent) {
      _notify();
      if (created > 0) {
        await logActivity(
          action: 'ADD',
          module: 'Master',
          title: 'Generated $created Khata-Wise Machines (M-01..M-08)',
        );
      }
    }
    return created;
  }

  Future<void> updateMachine(MachineModel machine) async {
    await _db.updateMachine(machine);
    final index = _machines.indexWhere((m) => m.id == machine.id);
    if (index != -1) {
      _machines[index] = machine;
      _machines.sort((a, b) {
        final cmpAcc = a.accountName.compareTo(b.accountName);
        if (cmpAcc != 0) return cmpAcc;
        return a.machineNo.compareTo(b.machineNo);
      });
      _notify();
    }
  }

}
