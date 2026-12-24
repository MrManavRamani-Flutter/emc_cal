part of 'dashboard_screen.dart';

extension _DashboardTrendCharts on _DashboardScreenState {
  // --- 4. Trend & Profit/Loss (+ / -) Chart Card ---
  Widget _buildTrendChartCard(ProductionProvider provider, String currency) {
    final isDark = provider.settings.isDarkMode;
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);
    final summary = provider.getTrendSummary(
      _selectedTrendPeriod,
      _selectedTrendAccount == 'All' ? null : _selectedTrendAccount,
    );
    final isPos = summary.isPositive;
    final diffFormatted = NumberFormat('#,##,##0.00##').format(summary.diffAmount.abs());
    final currentFormatted = NumberFormat('#,##,##0.00##').format(summary.currentAmount);

    final double maxPt = summary.points.isNotEmpty
        ? summary.points.map((p) => p.finalAmount).reduce(max)
        : 0.0;
    final double minPt = summary.points.isNotEmpty
        ? summary.points.map((p) => p.finalAmount).reduce(min)
        : 0.0;

    final hoveredPoint = (_hoveredMarketPointIndex != null &&
            _hoveredMarketPointIndex! < summary.points.length)
        ? summary.points[_hoveredMarketPointIndex!]
        : null;

    return Container(
      padding: AppTheme.cardPadding,
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Title, Period Switchers, Auto-Refresh Status & Manual Refresh Button
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 1420;
              final headerInfo = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isPos
                          ? (isDark ? const Color(0xFF064E3B).withValues(alpha: 0.4) : AppTheme.successGreenLight)
                          : (isDark ? const Color(0xFF450A0A).withValues(alpha: 0.4) : AppTheme.dangerRedLight),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isPos
                            ? (isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0))
                            : (isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA)),
                      ),
                    ),
                    child: Icon(
                      isPos ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                      color: isPos ? AppTheme.successGreen : AppTheme.dangerRed,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _selectedTrendAccount == 'All'
                                ? 'Performance & Trend (All Factory)'
                                : '$_selectedTrendAccount Performance Trend',
                            style: TextStyle(
                              fontSize: AppTheme.fontLg,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isPos ? AppTheme.successGreen : AppTheme.dangerRed,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isPos ? 'PLUS (+)' : 'MINUS (-)',
                              style: const TextStyle(
                                fontSize: AppTheme.fontXsPlus,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _selectedTrendAccount == 'All'
                            ? 'Factory-wide Day-to-Day, Weekly, Monthly & Yearly financial trend'
                            : 'Dedicated financial trend & production graph for $_selectedTrendAccount',
                        style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context)),
                      ),
                    ],
                  ),
                ],
              );

              final controls = Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Khata / Category Selector Pills (All Factory, Beads, 250 Area, 400 Area)
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkNavy : AppTheme.slateSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _trendAccountPill('All Factory', 'All', null, accent, isDark),
                        ...provider.accounts.map((acc) {
                          return _trendAccountPill(
                            acc.name,
                            acc.name,
                            AppTheme.parseColor(acc.colorHex),
                            accent,
                            isDark,
                          );
                        }),
                      ],
                    ),
                  ),
                  // Chart View Mode Switcher: Market Chart vs Bar Chart
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkNavy : AppTheme.slateSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _chartModePill('Market Chart', 'market', Icons.show_chart_rounded, accent, isDark),
                        _chartModePill('Bar Chart', 'bar', Icons.bar_chart_rounded, accent, isDark),
                      ],
                    ),
                  ),

                  // If Market Chart: Wave Glow vs Candlestick sub-toggle
                  if (_chartType == 'market')
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.darkNavy : AppTheme.slateSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _marketStylePill('Area Wave', 'line', accent, isDark),
                          _marketStylePill('Candles', 'candle', accent, isDark),
                        ],
                      ),
                    ),

                  // Period Selector Pills
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkNavy : AppTheme.slateSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _trendPeriodPill('Day to Day', TrendPeriod.day, accent, isDark),
                        _trendPeriodPill('Weekly', TrendPeriod.week, accent, isDark),
                        _trendPeriodPill('Monthly', TrendPeriod.month, accent, isDark),
                        _trendPeriodPill('Yearly', TrendPeriod.year, accent, isDark),
                      ],
                    ),
                  ),

                  // Auto-Refresh Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _countdownSeconds > 0
                          ? (isDark ? const Color(0xFF064E3B).withValues(alpha: 0.35) : const Color(0xFFF0FDF4))
                          : (isDark ? AppTheme.darkNavy : AppTheme.slateBackground),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _countdownSeconds > 0
                            ? (isDark ? const Color(0xFF065F46) : const Color(0xFFBBF7D0))
                            : AppTheme.border(context),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _countdownSeconds > 0 ? const Color(0xFF16A34A) : AppTheme.darkTextMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _countdownSeconds > 0 ? 'Live Sync (${_countdownSeconds}s)' : 'Manual Sync',
                          style: TextStyle(
                            fontSize: AppTheme.fontSmPlus,
                            fontWeight: FontWeight.w600,
                            color: _countdownSeconds > 0
                                ? (isDark ? const Color(0xFF34D399) : const Color(0xFF15803D))
                                : AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Manual Refresh Button
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        provider.refreshData(silent: false);
                        _chartAnimCtrl.forward(from: 0.0);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.border(context)),
                          borderRadius: BorderRadius.circular(8),
                          color: isDark ? AppTheme.darkNavy : Colors.transparent,
                        ),
                        child: Icon(Icons.refresh_rounded, size: 18, color: accent),
                      ),
                    ),
                  ),
                ],
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    headerInfo,
                    const SizedBox(height: 12),
                    controls,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  headerInfo,
                  const SizedBox(width: 16),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: controls,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Trend Metrics Strip with Financial Period High & Low Markers
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Wrap(
              spacing: 20,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Current Period Revenue
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Current Period: ', style: TextStyle(fontSize: AppTheme.fontMdPlus, color: AppTheme.textSecondary(context))),
                    Text(
                      '$currency$currentFormatted',
                      style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
                // Growth Status Chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPos
                        ? (isDark ? const Color(0xFF064E3B).withValues(alpha: 0.35) : AppTheme.successGreenLight)
                        : (isDark ? const Color(0xFF450A0A).withValues(alpha: 0.35) : AppTheme.dangerRedLight),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isPos
                          ? (isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0))
                          : (isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPos ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                        size: 14,
                        color: isPos ? AppTheme.successGreen : AppTheme.dangerRed,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isPos
                            ? 'PLUS (+$currency$diffFormatted | +${summary.percentDiff.toStringAsFixed(1)}%)'
                            : 'MINUS (-$currency$diffFormatted | -${summary.percentDiff.toStringAsFixed(1)}%)',
                        style: TextStyle(
                          fontSize: AppTheme.fontMd,
                          fontWeight: FontWeight.bold,
                          color: isPos
                              ? (isDark ? const Color(0xFF34D399) : AppTheme.successGreenDark)
                              : (isDark ? const Color(0xFFF87171) : AppTheme.dangerRedDark),
                        ),
                      ),
                    ],
                  ),
                ),
                // Total Stitches in Range
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.grain_rounded, size: 15, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      'Stitches: ${NumberFormat('#,##,###').format(summary.totalStitch)} (${summary.entryCount} Entries)',
                      style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
                // Financial High & Low indicators
                if (summary.points.isNotEmpty) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('▲ HIGH', style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.bold, color: AppTheme.successGreen)),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$currency${NumberFormat('#,##,##0.00##').format(maxPt)}',
                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerRed.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('▼ LOW', style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.bold, color: AppTheme.dangerRed)),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$currency${NumberFormat('#,##,##0.00##').format(minPt)}',
                        style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Interactive Hover Banner for Market Point Inspection
          if (hoveredPoint != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.slateDark : AppTheme.slateSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accent.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.insights_rounded, size: 16, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    'Selected Point: ${hoveredPoint.label} (${DateFormat('dd-MM-yyyy').format(hoveredPoint.date)})',
                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                  const Spacer(),
                  Text(
                    'Revenue: $currency${NumberFormat('#,##,##0.00##').format(hoveredPoint.finalAmount)}  •  Stitches: ${NumberFormat('#,##,###').format(hoveredPoint.totalStitch)}  •  Trend: ',
                    style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textSecondary(context)),
                  ),
                  Text(
                    hoveredPoint.percentChange >= 0
                        ? '+${hoveredPoint.percentChange.toStringAsFixed(1)}% Bullish'
                        : '${hoveredPoint.percentChange.toStringAsFixed(1)}% Bearish',
                    style: TextStyle(
                      fontSize: AppTheme.fontSmPlus,
                      fontWeight: FontWeight.bold,
                      color: hoveredPoint.isPositive ? AppTheme.successGreen : AppTheme.dangerRed,
                    ),
                  ),
                ],
              ),
            ),

          // Chart Visualization Area (Market Chart or Bar Chart)
          SizedBox(
            height: 230,
            child: summary.points.isEmpty
                ? Center(
                    child: Text('No records available for this period', style: TextStyle(color: AppTheme.textSecondary(context))),
                  )
                : (_chartType == 'market'
                    ? _buildMarketChart(summary, currency, accent, isDark)
                    : _buildBarChart(summary, currency, accent, isDark)),
          ),
        ],
      ),
    );
  }

  // --- 4.1. Financial Market Chart with MouseRegion hover tracking ---
  Widget _buildMarketChart(TrendSummary summary, String currency, Color accent, bool isDark) {
    return LayoutBuilder(
          builder: (context, constraints) {
            return MouseRegion(
              onHover: (event) {
                final count = summary.points.length;
                if (count <= 1) return;
                const padLeft = 16.0;
                const padRight = 72.0;
                final chartWidth = constraints.maxWidth - padLeft - padRight;
                if (chartWidth <= 0) return;
                final stepX = chartWidth / (count - 1);
                final relX = event.localPosition.dx - padLeft;
                final idx = ((relX + stepX / 2) / stepX).floor().clamp(0, count - 1);
                if (_hoveredMarketPointIndex != idx) {
                  _updateState(() => _hoveredMarketPointIndex = idx);
                }
              },
              onExit: (_) {
                if (_hoveredMarketPointIndex != null) {
                  _updateState(() => _hoveredMarketPointIndex = null);
                }
              },
              child: CustomPaint(
                size: Size(constraints.maxWidth, 230),
                painter: MarketChartPainter(
                  points: summary.points,
                  progress: 1.0,
                  isDark: isDark,
                  accent: accent,
                  currency: currency,
                  style: _marketStyle,
                  hoveredIndex: _hoveredMarketPointIndex,
                ),
              ),
            );
          },
        );
  }

  // --- 4.2. Bar Comparison Chart ---
}
