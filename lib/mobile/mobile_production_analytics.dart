import 'package:flutter/material.dart';

import '../models/account_model.dart';
import '../models/app_user.dart';
import '../models/machine_model.dart';
import '../models/production_record.dart';

enum MobileDateFilterMode {
  today('Today'),
  yesterday('Yesterday'),
  thisMonth('This Month'),
  prevMonth('Prev Month'),
  pickMonth('Pick Month'),
  selectDate('Select Date');

  final String label;
  const MobileDateFilterMode(this.label);
}

class DailyTrendPoint {
  final DateTime date;
  final double amount;
  final int stitch;

  const DailyTrendPoint({
    required this.date,
    required this.amount,
    required this.stitch,
  });
}

class KhataMobileStat {
  final String khataName;
  final String colorHex;
  final int filledSlots;
  final int expectedSlots;
  final int totalStitch;
  final double totalAmount;
  final double prevAmount;

  const KhataMobileStat({
    required this.khataName,
    required this.colorHex,
    required this.filledSlots,
    required this.expectedSlots,
    required this.totalStitch,
    required this.totalAmount,
    required this.prevAmount,
  });

  double get deltaAmount => totalAmount - prevAmount;
  double? get deltaPct => prevAmount > 0 ? ((totalAmount - prevAmount) / prevAmount) * 100.0 : null;
}

class MobilePeriodSummary {
  final DateTimeRange currentRange;
  final DateTimeRange baselineRange;
  final String currentLabel;
  final String baselineLabel;

  final List<ProductionRecord> currentRecords;
  final int filledSlots;
  final int expectedSlots;

  final double totalAmount;
  final int totalStitch;
  final double prevAmount;
  final int prevStitch;

  final double dayAmount;
  final int dayStitch;
  final int dayFilled;
  final double prevDayAmount;

  final double nightAmount;
  final int nightStitch;
  final int nightFilled;
  final double prevNightAmount;

  final List<KhataMobileStat> khataStats;
  final List<DailyTrendPoint> dailyTrend;
  final List<String> missingSlots;
  final List<ProductionRecord> idleRecords;
  final List<ProductionRecord> lowOutputRecords;

  const MobilePeriodSummary({
    required this.currentRange,
    required this.baselineRange,
    required this.currentLabel,
    required this.baselineLabel,
    required this.currentRecords,
    required this.filledSlots,
    required this.expectedSlots,
    required this.totalAmount,
    required this.totalStitch,
    required this.prevAmount,
    required this.prevStitch,
    required this.dayAmount,
    required this.dayStitch,
    required this.dayFilled,
    required this.prevDayAmount,
    required this.nightAmount,
    required this.nightStitch,
    required this.nightFilled,
    required this.prevNightAmount,
    required this.khataStats,
    required this.dailyTrend,
    required this.missingSlots,
    required this.idleRecords,
    required this.lowOutputRecords,
  });

  double get deltaAmount => totalAmount - prevAmount;
  double? get deltaAmountPct => prevAmount > 0 ? (deltaAmount / prevAmount) * 100.0 : null;
  int get deltaStitch => totalStitch - prevStitch;
  double? get deltaStitchPct => prevStitch > 0 ? (deltaStitch / prevStitch) * 100.0 : null;
  int get unfilledSlots => (expectedSlots - filledSlots).clamp(0, expectedSlots);
}

/// Pure-Dart analytics engine for Mobile Read-Only Viewer:
/// computes current vs. previous period ("kitna huva & kitna kam hai"),
/// Day/Night split, Khata breakdown, missing slots, idle & low-output machines.
class MobileProductionAnalytics {
  MobileProductionAnalytics._();

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isIdleRecord(ProductionRecord r) {
    final upper = r.notes.trim().toUpperCase();
    if (ProductionRecord.quickNoteOptions.contains(upper)) return true;
    return !r.isCustomCalcMethod && r.totalStitch == 0;
  }

  static ({DateTimeRange current, DateTimeRange baseline, String curLabel, String baseLabel})
      resolveRanges({
    required MobileDateFilterMode mode,
    required DateTime selectedDate,
    required DateTime selectedMonth,
    DateTime? nowOverride,
  }) {
    final now = _dayOnly(nowOverride ?? DateTime.now());
    switch (mode) {
      case MobileDateFilterMode.today:
        final prev = now.subtract(const Duration(days: 1));
        return (
          current: DateTimeRange(start: now, end: now),
          baseline: DateTimeRange(start: prev, end: prev),
          curLabel: 'Today',
          baseLabel: 'Yesterday',
        );
      case MobileDateFilterMode.yesterday:
        final yest = now.subtract(const Duration(days: 1));
        final dayBefore = now.subtract(const Duration(days: 2));
        return (
          current: DateTimeRange(start: yest, end: yest),
          baseline: DateTimeRange(start: dayBefore, end: dayBefore),
          curLabel: 'Yesterday',
          baseLabel: 'Prev Day',
        );
      case MobileDateFilterMode.selectDate:
        final d = _dayOnly(selectedDate);
        final prev = d.subtract(const Duration(days: 1));
        return (
          current: DateTimeRange(start: d, end: d),
          baseline: DateTimeRange(start: prev, end: prev),
          curLabel: '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}',
          baseLabel: 'Prev Day',
        );
      case MobileDateFilterMode.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        final prevMonthStart = DateTime(now.year, now.month - 1, 1);
        final prevMonthDays = DateTime(now.year, now.month, 0).day;
        final clampedEndDay = now.day.clamp(1, prevMonthDays);
        final prevEnd = DateTime(prevMonthStart.year, prevMonthStart.month, clampedEndDay);
        return (
          current: DateTimeRange(start: start, end: now),
          baseline: DateTimeRange(start: prevMonthStart, end: prevEnd),
          curLabel: 'This Month (1-${now.day})',
          baseLabel: 'Prev Month (1-$clampedEndDay)',
        );
      case MobileDateFilterMode.prevMonth:
        final start = DateTime(now.year, now.month - 1, 1);
        final end = DateTime(now.year, now.month, 0);
        final bStart = DateTime(start.year, start.month - 1, 1);
        final bEnd = DateTime(start.year, start.month, 0);
        return (
          current: DateTimeRange(start: start, end: end),
          baseline: DateTimeRange(start: bStart, end: bEnd),
          curLabel: 'Prev Month',
          baseLabel: '2 Months Ago',
        );
      case MobileDateFilterMode.pickMonth:
        final start = DateTime(selectedMonth.year, selectedMonth.month, 1);
        final end = DateTime(selectedMonth.year, selectedMonth.month + 1, 0);
        final bStart = DateTime(start.year, start.month - 1, 1);
        final bEnd = DateTime(start.year, start.month, 0);
        return (
          current: DateTimeRange(start: start, end: end),
          baseline: DateTimeRange(start: bStart, end: bEnd),
          curLabel: '${start.month.toString().padLeft(2, '0')}/${start.year}',
          baseLabel: 'Prev Month',
        );
    }
  }

  static bool _inRange(DateTime d, DateTimeRange r) {
    final day = _dayOnly(d);
    return !day.isBefore(r.start) && !day.isAfter(r.end);
  }

  static MobilePeriodSummary compute({
    required List<ProductionRecord> allRecords,
    required List<AccountModel> accounts,
    required List<MachineModel> machines,
    required MobileDateFilterMode mode,
    required DateTime selectedDate,
    required DateTime selectedMonth,
    required String khataFilter,
    required int lowThreshold,
    AppUser? activeUser,
    DateTime? nowOverride,
  }) {
    final ranges = resolveRanges(
      mode: mode,
      selectedDate: selectedDate,
      selectedMonth: selectedMonth,
      nowOverride: nowOverride,
    );

    bool allowed(String khata) {
      if (activeUser != null && !activeUser.canViewKhata(khata)) return false;
      if (khataFilter != 'All Khatas' &&
          khata.trim().toLowerCase() != khataFilter.trim().toLowerCase()) {
        return false;
      }
      return true;
    }

    final curRecs = allRecords
        .where((r) => allowed(r.accountName) && _inRange(r.date, ranges.current))
        .toList();
    final prevRecs = allRecords
        .where((r) => allowed(r.accountName) && _inRange(r.date, ranges.baseline))
        .toList();

    final realCur = curRecs.where((r) => !r.isSample).toList();
    final realPrev = prevRecs.where((r) => !r.isSample).toList();

    final totalAmount = realCur.fold<double>(0.0, (s, r) => s + r.finalAmount);
    final totalStitch = realCur.fold<int>(0, (s, r) => s + r.totalStitch);
    final prevAmount = realPrev.fold<double>(0.0, (s, r) => s + r.finalAmount);
    final prevStitch = realPrev.fold<int>(0, (s, r) => s + r.totalStitch);

    final dayCur = realCur.where((r) => r.shift.toLowerCase() == 'day').toList();
    final nightCur = realCur.where((r) => r.shift.toLowerCase() == 'night').toList();
    final dayPrev = realPrev.where((r) => r.shift.toLowerCase() == 'day').toList();
    final nightPrev = realPrev.where((r) => r.shift.toLowerCase() == 'night').toList();

    final activeMachines = machines.where((m) => m.isActive && allowed(m.accountName)).toList();
    final daysCount = ranges.current.end.difference(ranges.current.start).inDays + 1;
    final expectedSlots = activeMachines.length * 2 * daysCount;

    final filledSlotKeys = <String>{};
    for (final r in curRecs) {
      final d = _dayOnly(r.date);
      filledSlotKeys.add(
        '${d.toIso8601String().substring(0, 10)}|${r.accountName.trim().toLowerCase()}|${r.machineNo.trim().toUpperCase()}|${r.shift.trim().toLowerCase()}',
      );
    }

    // Missing slots (only enumerated for single-day views to stay concise on mobile)
    final missingSlots = <String>[];
    if (daysCount == 1) {
      final dStr = ranges.current.start.toIso8601String().substring(0, 10);
      for (final m in activeMachines) {
        for (final sh in const ['Day', 'Night']) {
          final k = '$dStr|${m.accountName.trim().toLowerCase()}|${m.machineNo.trim().toUpperCase()}|${sh.toLowerCase()}';
          if (!filledSlotKeys.contains(k)) {
            missingSlots.add('${m.accountName} • ${m.machineNo} ($sh)');
          }
        }
      }
    }

    // Khata-wise stats
    final visibleAccounts = accounts.where((a) => allowed(a.name)).toList();
    final khataStats = visibleAccounts.map((acc) {
      final kName = acc.name;
      final kCur = realCur.where((r) => r.accountName.toLowerCase() == kName.toLowerCase()).toList();
      final kPrev = realPrev.where((r) => r.accountName.toLowerCase() == kName.toLowerCase()).toList();
      final kMachines = activeMachines.where((m) => m.accountName.toLowerCase() == kName.toLowerCase()).length;
      final kFilled = filledSlotKeys
          .where((k) => k.contains('|${kName.toLowerCase()}|'))
          .length;
      return KhataMobileStat(
        khataName: kName,
        colorHex: acc.colorHex,
        filledSlots: kFilled,
        expectedSlots: kMachines * 2 * daysCount,
        totalStitch: kCur.fold<int>(0, (s, r) => s + r.totalStitch),
        totalAmount: kCur.fold<double>(0.0, (s, r) => s + r.finalAmount),
        prevAmount: kPrev.fold<double>(0.0, (s, r) => s + r.finalAmount),
      );
    }).toList();

    final idleRecords = curRecs.where(isIdleRecord).toList();
    final lowOutputRecords = realCur
        .where((r) => !isIdleRecord(r) && !r.isCustomCalcMethod && r.totalStitch > 0 && r.totalStitch < lowThreshold)
        .toList()
      ..sort((a, b) => a.totalStitch.compareTo(b.totalStitch));

    // Daily trend for multi-day views (or 7-day context on single-day views)
    final trendMap = <DateTime, ({double amt, int st})>{};
    for (final r in realCur) {
      final d = _dayOnly(r.date);
      final prev = trendMap[d];
      trendMap[d] = (
        amt: (prev?.amt ?? 0.0) + r.finalAmount,
        st: (prev?.st ?? 0) + r.totalStitch,
      );
    }
    final dailyTrend = trendMap.entries
        .map((e) => DailyTrendPoint(date: e.key, amount: e.value.amt, stitch: e.value.st))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return MobilePeriodSummary(
      currentRange: ranges.current,
      baselineRange: ranges.baseline,
      currentLabel: ranges.curLabel,
      baselineLabel: ranges.baseLabel,
      currentRecords: curRecs,
      filledSlots: filledSlotKeys.length,
      expectedSlots: expectedSlots,
      totalAmount: totalAmount,
      totalStitch: totalStitch,
      prevAmount: prevAmount,
      prevStitch: prevStitch,
      dayAmount: dayCur.fold<double>(0.0, (s, r) => s + r.finalAmount),
      dayStitch: dayCur.fold<int>(0, (s, r) => s + r.totalStitch),
      dayFilled: dayCur.length,
      prevDayAmount: dayPrev.fold<double>(0.0, (s, r) => s + r.finalAmount),
      nightAmount: nightCur.fold<double>(0.0, (s, r) => s + r.finalAmount),
      nightStitch: nightCur.fold<int>(0, (s, r) => s + r.totalStitch),
      nightFilled: nightCur.length,
      prevNightAmount: nightPrev.fold<double>(0.0, (s, r) => s + r.finalAmount),
      khataStats: khataStats,
      dailyTrend: dailyTrend,
      missingSlots: missingSlots,
      idleRecords: idleRecords,
      lowOutputRecords: lowOutputRecords,
    );
  }
}

