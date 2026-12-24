part of 'analytics_screen.dart';

extension _AnalyticsChartsPart on _AnalyticsScreenState {
  Widget _buildDateWiseChart(List<_DateStat> stats, Color accent, bool isDark) {
    if (stats.isEmpty) return const SizedBox();

    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    final maxStitch = stats.map((s) => s.totalStitches).reduce(max);
    final safeMax = maxStitch > 0 ? maxStitch : 1;

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: LayoutBuilder(
            builder: (context, bc) {
              final minChartWidth = stats.length * 56.0;
              final needsScroll = minChartWidth > bc.maxWidth;
              final row = Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: stats.map((stat) {
                  final ratio = (stat.totalStitches / safeMax).clamp(0.05, 1.0);
                  final barItem = Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${(stat.totalStitches / 1000).toStringAsFixed(0)}k',
                          style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
                        ),
                        const SizedBox(height: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 88),
                          child: Container(
                            width: needsScroll ? 36 : null,
                            height: (160 * ratio).toDouble(),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [accent, accent.withValues(alpha: 0.7)],
                              ),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          stat.dateLabel,
                          style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                  return needsScroll ? SizedBox(width: 56, child: barItem) : Expanded(child: barItem);
                }).toList(),
              );
              return needsScroll
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: minChartWidth, child: row),
                    )
                  : row;
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 12, height: 12, color: accent),
            const SizedBox(width: 6),
            Text(AppStrings.t(lang, en: 'Date-wise Stitch Volume', gu: 'તારીખ મુજબ ટાંકા વોલ્યુમ', hi: 'तारीख अनुसार स्टिच वॉल्यूम'), style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context))),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressTrendChart(List<_DateStat> stats, Color accent, bool isDark) {
    if (stats.isEmpty) return const SizedBox();

    final values = stats
        .map((s) => _progressUseAmount ? s.totalAmount : s.totalStitches.toDouble())
        .toList();
    final labels = stats.map((s) => s.dateLabel).toList();

    final double latestVal = values.last;
    final double prevVal = values.length >= 2 ? values[values.length - 2] : latestVal;
    final double delta = latestVal - prevVal;
    final double pctChange = (values.length >= 2 && prevVal > 0) ? (delta / prevVal) * 100.0 : 0.0;
    final bool isUp = delta > 0;
    final bool isDown = delta < 0;

    final Color trendColor = isUp
        ? AppTheme.successGreenDark
        : (isDown ? AppTheme.dangerRedDark : accent);
    final IconData trendIcon = isUp
        ? Icons.trending_up_rounded
        : (isDown ? Icons.trending_down_rounded : Icons.trending_flat_rounded);
    final String trendLabel = values.length < 2
        ? 'Single Day Baseline'
        : isUp
            ? '+${pctChange.toStringAsFixed(1)}% UP vs previous day'
            : isDown
                ? '${pctChange.toStringAsFixed(1)}% DOWN vs previous day'
                : '0.0% Flat vs previous day';

    final maxVal = values.reduce(max);
    final minVal = values.reduce(min);
    final avgVal = values.reduce((a, b) => a + b) / values.length;

    String fmtVal(double v) {
      if (_progressUseAmount) {
        return '₹${NumberFormat('#,##,##0').format(v)}';
      }
      if (v >= 100000) return '${(v / 100000).toStringAsFixed(2)}L';
      if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
      return v.toStringAsFixed(0);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Trend & Metric Switcher Bar
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: trendColor.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: trendColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(trendIcon, size: 17, color: trendColor),
                  const SizedBox(width: 6),
                  Text(
                    trendLabel,
                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: trendColor),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _progressMetricChip('Peak: ${fmtVal(maxVal)}', AppTheme.successGreenDark, isDark),
                _progressMetricChip('Avg: ${fmtVal(avgVal)}', accent, isDark),
                _progressMetricChip('Low: ${fmtVal(minVal)}', Colors.amber.shade700, isDark),
                ChoiceChip(
                  label: Text(
                    _progressUseAmount ? 'Amount (₹)' : 'Stitches',
                    style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                  ),
                  selected: _progressUseAmount,
                  selectedColor: accent.withValues(alpha: 0.2),
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => _updateState(() => _progressUseAmount = !_progressUseAmount),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Up/Down Line & Area Chart
        SizedBox(
          height: 230,
          width: double.infinity,
          child: CustomPaint(
            painter: _ProgressLinePainter(
              values: values,
              labels: labels,
              isAmount: _progressUseAmount,
              accent: accent,
              upColor: AppTheme.successGreenDark,
              downColor: AppTheme.dangerRedDark,
              gridColor: AppTheme.border(context),
              textColor: AppTheme.textPrimary(context),
              mutedColor: AppTheme.textMuted(context),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendDot(AppTheme.successGreenDark, 'Going UP'),
            const SizedBox(width: 18),
            _legendDot(AppTheme.dangerRedDark, 'Going DOWN'),
            const SizedBox(width: 18),
            _legendDot(accent, 'Baseline / Flat'),
          ],
        ),
      ],
    );
  }

  Widget _progressMetricChip(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(text, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context))),
      ],
    );
  }

  Widget _buildMachineComparisonChart(List<_MachineStat> stats, Color accent, bool isDark) {
    if (stats.isEmpty) return const SizedBox();

    final maxStitches = stats.map((s) => s.totalStitches).reduce(max);
    final safeMax = maxStitches > 0 ? maxStitches : 1;

    return Column(
      children: stats.map((m) {
        final ratio = (m.totalStitches / safeMax).clamp(0.02, 1.0);
        final isTop = m == stats.first;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              SizedBox(
                width: 130,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        m.machineNo,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody),
                      ),
                    ),
                    if (isTop) ...[
                      const SizedBox(width: 3),
                      const Icon(Icons.workspace_premium_rounded, size: 13, color: AppTheme.amberAccent),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: 24,
                    color: AppTheme.surfaceSubtle(context),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: ratio,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isTop
                                ? [Colors.amber.shade600, Colors.amber.shade400]
                                : [accent, accent.withValues(alpha: 0.7)],
                          ),
                        ),
                        child: Text(
                          NumberFormat('#,##,###').format(m.totalStitches),
                          style: TextStyle(
                            fontSize: AppTheme.fontSm,
                            fontWeight: FontWeight.bold,
                            color: isTop ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 110,
                child: Text(
                  '₹ ${NumberFormat('#,##,##0.00').format(m.totalAmount)}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus, color: AppTheme.successGreenDark),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildShiftComparisonView(
    int dayStitches,
    int nightStitches,
    double dayAmount,
    double nightAmount,
    int totalStitches,
    double totalAmount,
    bool isDark,
  ) {
    final lang = context.select<ProductionProvider, String>((p) => p.settings.appLanguage);
    final dayRatio = totalStitches > 0 ? (dayStitches / totalStitches * 100).toStringAsFixed(1) : '0.0';
    final nightRatio = totalStitches > 0 ? (nightStitches / totalStitches * 100).toStringAsFixed(1) : '0.0';

    return Row(
      children: [
        // Day Shift Card
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.slateDark : Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade400, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.wb_sunny_rounded, color: Colors.amber.shade800, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      AppStrings.t(lang, en: 'Day Shift', gu: 'દિવસની શિફ્ટ', hi: 'दिन की शिफ्ट'),
                      style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.amber.shade400, borderRadius: BorderRadius.circular(6)),
                      child: Text('$dayRatio%', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: Colors.black)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Total Stitches: ${NumberFormat('#,##,###').format(dayStitches)}', style: const TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Revenue: ₹ ${NumberFormat('#,##,##0.00').format(dayAmount)}', style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),

        // Night Shift Card
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.slateDark : Colors.indigo.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.indigo.shade400, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.nightlight_round, color: Colors.indigo.shade600, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      AppStrings.t(lang, en: 'Night Shift', gu: 'રાતની શિફ્ટ', hi: 'रात की शिफ्ट'),
                      style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: Colors.indigo.shade900),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.indigo.shade500, borderRadius: BorderRadius.circular(6)),
                      child: Text('$nightRatio%', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Total Stitches: ${NumberFormat('#,##,###').format(nightStitches)}', style: const TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Revenue: ₹ ${NumberFormat('#,##,##0.00').format(nightAmount)}', style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.successGreenDark)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Helpers ---

  Widget _presetChip(String label, Color accent) {
    final isSelected = _datePreset == label;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: AppTheme.fontSm)),
        selected: isSelected,
        onSelected: (_) => _setDatePreset(label),
        selectedColor: accent.withValues(alpha: 0.2),
        labelStyle: TextStyle(
          color: isSelected ? accent : AppTheme.textPrimary(context),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _chartModeBtn(String label, int mode, IconData icon, Color accent) {
    final isSelected = _chartMode == mode;
    return InkWell(
      onTap: () => _updateState(() => _chartMode = mode),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: isSelected ? AppTheme.contrastText(accent) : AppTheme.textMuted(context)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontSmPlus,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppTheme.contrastText(accent) : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropdownField({
    required String label,
    required IconData icon,
    required String value,
    required List<String> items,
    Map<String, String>? itemLabels,
    required ValueChanged<String?> onChanged,
    required BuildContext context,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
        const SizedBox(height: 4),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : items.first,
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down_rounded),
              items: items.map((it) {
                return DropdownMenuItem(
                  value: it,
                  child: Row(
                    children: [
                      Icon(icon, size: 15, color: AppTheme.textMuted(context)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          itemLabels?[it] ?? it,
                          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: it == value ? FontWeight.bold : FontWeight.normal),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.25 : 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context), letterSpacing: -0.2), overflow: TextOverflow.ellipsis),
                Text(subtitle, style: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.textMuted(context)), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateStat {
  final String dateLabel;
  final DateTime date;
  int totalStitches = 0;
  double totalAmount = 0.0;
  int entriesCount = 0;

  _DateStat({required this.dateLabel, required this.date});
}

class _MachineStat {
  final String machineNo;
  final String machineName;
  int totalStitches = 0;
  double totalAmount = 0.0;
  int batchesCount = 0;

  _MachineStat({required this.machineNo, required this.machineName});
}

class _ProgressLinePainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final bool isAmount;
  final Color accent;
  final Color upColor;
  final Color downColor;
  final Color gridColor;
  final Color textColor;
  final Color mutedColor;

  _ProgressLinePainter({
    required this.values,
    required this.labels,
    required this.isAmount,
    required this.accent,
    required this.upColor,
    required this.downColor,
    required this.gridColor,
    required this.textColor,
    required this.mutedColor,
  });

  String _formatShort(double v) {
    if (isAmount) {
      if (v >= 100000) return '₹${(v / 100000).toStringAsFixed(1)}L';
      if (v >= 1000) return '₹${(v / 1000).toStringAsFixed(1)}k';
      return '₹${v.toStringAsFixed(0)}';
    }
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}k';
    return v.toStringAsFixed(0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const double leftPad = 18;
    const double rightPad = 18;
    const double topPad = 28;
    const double bottomPad = 28;

    final chartW = (size.width - leftPad - rightPad).clamp(1.0, double.infinity);
    final chartH = (size.height - topPad - bottomPad).clamp(1.0, double.infinity);

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (int g = 0; g <= 3; g++) {
      final y = topPad + (chartH / 3) * g;
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartW, y), gridPaint);
    }

    final double maxVal = values.reduce(max);
    final double minVal = values.reduce(min);
    final double range = (maxVal - minVal).abs();

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? leftPad + chartW / 2
          : leftPad + (chartW * i / (values.length - 1));
      final norm = range < 0.0001 ? 0.5 : (values[i] - minVal) / range;
      final y = topPad + chartH * (1.0 - (0.15 + 0.75 * norm));
      points.add(Offset(x, y));
    }

    // Subtle area fill under curve
    if (points.length >= 2) {
      final fillPath = Path()..moveTo(points.first.dx, topPad + chartH);
      for (final pt in points) {
        fillPath.lineTo(pt.dx, pt.dy);
      }
      fillPath.lineTo(points.last.dx, topPad + chartH);
      fillPath.close();

      final overallUp = values.last >= values.first;
      final fillColor = overallUp ? upColor : downColor;
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fillColor.withValues(alpha: 0.22), fillColor.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);
    }

    // Segments colored green (UP), red (DOWN), or accent (flat)
    for (int i = 1; i < points.length; i++) {
      final segColor = values[i] > values[i - 1]
          ? upColor
          : (values[i] < values[i - 1] ? downColor : accent);
      final segPaint = Paint()
        ..color = segColor
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(points[i - 1], points[i], segPaint);
    }

    // Nodes, value labels, and date labels (stride when crowded so labels never overlap)
    final labelStride = (points.length / 8).ceil().clamp(1, points.length);
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final Color nodeColor = i == 0
          ? accent
          : (values[i] > values[i - 1]
              ? upColor
              : (values[i] < values[i - 1] ? downColor : accent));

      canvas.drawCircle(pt, 5.5, Paint()..color = nodeColor);
      canvas.drawCircle(pt, 2.5, Paint()..color = Colors.white);

      final showLabel = points.length <= 10 || i % labelStride == 0 || i == points.length - 1;
      if (!showLabel) continue;

      final valTp = TextPainter(
        text: TextSpan(
          text: _formatShort(values[i]),
          style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: textColor),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      valTp.layout();
      valTp.paint(canvas, Offset(pt.dx - valTp.width / 2, pt.dy - 18));

      final lblTp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w600, color: mutedColor),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      lblTp.paint(canvas, Offset(pt.dx - lblTp.width / 2, topPad + chartH + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressLinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.isAmount != isAmount ||
        oldDelegate.accent != accent;
  }
}
