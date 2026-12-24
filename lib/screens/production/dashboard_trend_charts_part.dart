part of 'dashboard_screen.dart';

extension _DashboardTrendChartsPart on _DashboardScreenState {
  Widget _buildBarChart(TrendSummary summary, String currency, Color accent, bool isDark) {
    final maxAmount = summary.points.map((p) => p.finalAmount).fold(0.0, (m, a) => a > m ? a : m);
    final safeMax = maxAmount > 0 ? maxAmount : 1.0;

    return LayoutBuilder(
          builder: (context, constraints) {
            final count = summary.points.length;
            final barWidth = (constraints.maxWidth / (count * 2.2)).clamp(28.0, 60.0);

            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: summary.points.map((pt) {
                final heightRatio = (pt.finalAmount / safeMax).clamp(0.08, 1.0);
                final animatedHeight = heightRatio * 140.0;
                final ptPos = pt.isPositive;

                return Tooltip(
                  richMessage: TextSpan(
                    children: [
                      TextSpan(text: '${pt.label}\n', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontBody, color: Colors.white)),
                      TextSpan(text: 'Amount: $currency${NumberFormat('#,##,##0.00##').format(pt.finalAmount)}\n'),
                      TextSpan(text: 'Stitches: ${NumberFormat('#,##,###').format(pt.totalStitch)}\n'),
                      TextSpan(text: 'Entries: ${pt.entryCount}\n'),
                      TextSpan(
                        text: ptPos
                            ? 'Trend: ▲ +${pt.percentChange.toStringAsFixed(1)}%'
                            : 'Trend: ▼ ${pt.percentChange.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: ptPos ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5),
                        ),
                      ),
                    ],
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.darkNavy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // +/- Percentage Pill on top of bar
                      Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: ptPos
                                ? (isDark ? const Color(0xFF064E3B).withValues(alpha: 0.4) : AppTheme.successGreenLight)
                                : (isDark ? const Color(0xFF450A0A).withValues(alpha: 0.4) : AppTheme.dangerRedLight),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: ptPos
                                  ? (isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0))
                                  : (isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA)),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            pt.percentChange == 0.0
                                ? 'Base'
                                : (ptPos
                                    ? '+${pt.percentChange.toStringAsFixed(1)}%'
                                    : '${pt.percentChange.toStringAsFixed(1)}%'),
                            style: TextStyle(
                              fontSize: AppTheme.fontXxs,
                              fontWeight: FontWeight.bold,
                              color: ptPos
                                  ? (isDark ? const Color(0xFF34D399) : AppTheme.successGreenDark)
                                  : (isDark ? const Color(0xFFF87171) : AppTheme.dangerRedDark),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),

                      // Animated Gradient Bar
                      Container(
                        width: barWidth,
                        height: animatedHeight,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          gradient: LinearGradient(
                            colors: ptPos
                                ? [AppTheme.successGreen, const Color(0xFF047857)]
                                : [AppTheme.dangerRed, const Color(0xFFB91C1C)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: ptPos ? const Color(0x3310B981) : const Color(0x33EF4444),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // X-Axis Label
                      Text(
                        pt.label,
                        style: TextStyle(
                          fontSize: AppTheme.fontSm,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$currency${_formatCondensed(pt.finalAmount)}',
                        style: TextStyle(
                          fontSize: AppTheme.fontXs,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        );
  }

  // Helper toggle pill for Chart Mode ('market' vs 'bar')
  Widget _chartModePill(String title, String mode, IconData icon, Color accent, bool isDark) {
    final isSelected = _chartType == mode;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        if (_chartType != mode) {
          _updateState(() => _chartType = mode);
          _chartAnimCtrl.forward(from: 0.0);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppTheme.slateDark : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? accent : AppTheme.textSecondary(context),
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: AppTheme.fontMd,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? accent : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper toggle pill for Market Chart Style ('line' vs 'candle')
  Widget _marketStylePill(String title, String style, Color accent, bool isDark) {
    final isSelected = _marketStyle == style;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        if (_marketStyle != style) {
          _updateState(() => _marketStyle = style);
          _chartAnimCtrl.forward(from: 0.0);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppTheme.slateDark : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: AppTheme.fontSm,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? accent : AppTheme.textSecondary(context),
          ),
        ),
      ),
    );
  }

  Widget _trendAccountPill(String label, String value, Color? dotColor, Color accent, bool isDark) {
    final isSelected = _selectedTrendAccount == value;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        if (_selectedTrendAccount != value) {
          _updateState(() {
            _selectedTrendAccount = value;
            _hoveredMarketPointIndex = null;
          });
          _chartAnimCtrl.forward(from: 0.0);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppTheme.slateDark : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontMd,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? accent : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trendPeriodPill(String title, TrendPeriod period, Color accent, bool isDark) {
    final isSelected = _selectedTrendPeriod == period;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        if (_selectedTrendPeriod != period) {
          _updateState(() => _selectedTrendPeriod = period);
          _chartAnimCtrl.forward(from: 0.0);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppTheme.slateDark : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: AppTheme.fontMd,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? accent : AppTheme.textSecondary(context),
          ),
        ),
      ),
    );
  }

  String _formatCondensed(double val) {
    if (val >= 100000) {
      return '${(val / 100000).toStringAsFixed(1)}L';
    } else if (val >= 1000) {
      return '${(val / 1000).toStringAsFixed(1)}k';
    }
    return val.toStringAsFixed(0);
  }
}

class MarketChartPainter extends CustomPainter {
  final List<TrendDataPoint> points;
  final double progress;
  final bool isDark;
  final Color accent;
  final String currency;
  final String style; // 'line' or 'candle'
  final int? hoveredIndex;

  MarketChartPainter({
    required this.points,
    required this.progress,
    required this.isDark,
    required this.accent,
    required this.currency,
    required this.style,
    this.hoveredIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const double padLeft = 16.0;
    const double padRight = 72.0;
    const double padTop = 32.0;
    const double padBottom = 32.0;
    final double chartWidth = size.width - padLeft - padRight;
    final double chartHeight = size.height - padTop - padBottom;

    if (chartWidth <= 0 || chartHeight <= 0) return;

    // Find min and max
    double maxAmount = points.first.finalAmount;
    double minAmount = points.first.finalAmount;
    int maxStitches = points.first.totalStitch;

    for (final pt in points) {
      if (pt.finalAmount > maxAmount) maxAmount = pt.finalAmount;
      if (pt.finalAmount < minAmount) minAmount = pt.finalAmount;
      if (pt.totalStitch > maxStitches) maxStitches = pt.totalStitch;
    }

    if (maxAmount == minAmount) {
      maxAmount = maxAmount > 0 ? maxAmount * 1.15 : 1000.0;
      minAmount = minAmount > 0 ? minAmount * 0.85 : 0.0;
    } else {
      final range = maxAmount - minAmount;
      maxAmount += range * 0.12;
      minAmount = (minAmount - range * 0.08).clamp(0.0, double.infinity);
    }
    final double amountRange = maxAmount - minAmount > 0 ? maxAmount - minAmount : 1.0;
    final int safeMaxStitches = maxStitches > 0 ? maxStitches : 1;

    // 1. Draw horizontal grid lines and price axis labels
    final gridPaint = Paint()
      ..color = isDark ? AppTheme.slateMuted.withValues(alpha: 0.5) : AppTheme.slateBorder
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final textStyle = TextStyle(
      fontSize: AppTheme.fontXs,
      fontWeight: FontWeight.w600,
      color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
    );

    const int gridLevels = 4;
    for (int i = 0; i <= gridLevels; i++) {
      final double y = padTop + chartHeight * (i / gridLevels);
      final double levelAmount = maxAmount - (amountRange * (i / gridLevels));

      // Dashed grid line
      const double dashWidth = 4.0;
      const double dashSpace = 4.0;
      double startX = padLeft;
      while (startX < padLeft + chartWidth) {
        canvas.drawLine(
          Offset(startX, y),
          Offset((startX + dashWidth).clamp(padLeft, padLeft + chartWidth), y),
          gridPaint,
        );
        startX += dashWidth + dashSpace;
      }

      // Right-side price level text
      final textSpan = TextSpan(
        text: '$currency${_formatShortAmount(levelAmount)}',
        style: textStyle,
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(padLeft + chartWidth + 8, y - textPainter.height / 2));
    }

    // 2. Compute coordinates for each data point
    final List<Offset> coords = [];
    final int count = points.length;
    final double stepX = count > 1 ? chartWidth / (count - 1) : chartWidth / 2;

    for (int i = 0; i < count; i++) {
      final x = count > 1 ? padLeft + i * stepX : padLeft + chartWidth / 2;
      final ratio = ((points[i].finalAmount - minAmount) / amountRange).clamp(0.0, 1.0);
      final targetY = padTop + chartHeight * (1.0 - ratio);
      final baselineY = padTop + chartHeight;
      final currentY = baselineY - (baselineY - targetY) * progress;
      coords.add(Offset(x, currentY));
    }

    // 3. Draw volume/stitch histogram bars at bottom
    final double volMaxHeight = chartHeight * 0.22;
    final double barW = (chartWidth / (count * 2.5)).clamp(8.0, 24.0);
    final volPaint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < count; i++) {
      final pt = points[i];
      final stitchRatio = (pt.totalStitch / safeMaxStitches).clamp(0.08, 1.0);
      final volH = volMaxHeight * stitchRatio * progress;
      final x = coords[i].dx - barW / 2;
      final y = padTop + chartHeight - volH;

      volPaint.color = pt.isPositive
          ? AppTheme.successGreen.withValues(alpha: isDark ? 0.35 : 0.22)
          : AppTheme.dangerRed.withValues(alpha: isDark ? 0.35 : 0.22);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, barW, volH),
          const Radius.circular(3),
        ),
        volPaint,
      );
    }

    // 4. Style rendering: 'line' (Smooth Bezier + Glowing Area) or 'candle'
    if (style == 'line') {
      if (coords.length == 1) {
        final pt = coords.first;
        final pointPaint = Paint()..color = accent;
        canvas.drawCircle(pt, 6.0, pointPaint);
      } else {
        final path = Path();
        final fillPath = Path();

        path.moveTo(coords[0].dx, coords[0].dy);
        fillPath.moveTo(coords[0].dx, padTop + chartHeight);
        fillPath.lineTo(coords[0].dx, coords[0].dy);

        for (int i = 0; i < coords.length - 1; i++) {
          final p0 = coords[i];
          final p1 = coords[i + 1];
          final controlPointX = (p0.dx + p1.dx) / 2;

          path.cubicTo(controlPointX, p0.dy, controlPointX, p1.dy, p1.dx, p1.dy);
          fillPath.cubicTo(controlPointX, p0.dy, controlPointX, p1.dy, p1.dx, p1.dy);
        }

        fillPath.lineTo(coords.last.dx, padTop + chartHeight);
        fillPath.close();

        // Fill area gradient
        final fillGradient = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: isDark ? 0.42 : 0.28),
            accent.withValues(alpha: isDark ? 0.12 : 0.05),
            accent.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.65, 1.0],
        );

        final fillPaint = Paint()
          ..shader = fillGradient.createShader(
            Rect.fromLTWH(padLeft, padTop, chartWidth, chartHeight),
          )
          ..style = PaintingStyle.fill;
        canvas.drawPath(fillPath, fillPaint);

        // Glowing Line Stroke
        final glowPaint = Paint()
          ..color = accent.withValues(alpha: 0.35)
          ..strokeWidth = 5.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(path, glowPaint);

        final linePaint = Paint()
          ..color = accent
          ..strokeWidth = 2.6
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(path, linePaint);
      }

      // Draw node dots & glowing highlight beacon on latest / hovered point
      for (int i = 0; i < coords.length; i++) {
        final pt = coords[i];
        final isHovered = hoveredIndex == i;
        final isLast = i == coords.length - 1;

        if (isHovered || isLast) {
          canvas.drawCircle(
            pt,
            isHovered ? 9.0 : 7.0,
            Paint()..color = accent.withValues(alpha: 0.28),
          );
        }

        canvas.drawCircle(
          pt,
          isHovered ? 5.5 : 4.0,
          Paint()..color = isDark ? AppTheme.darkNavy : Colors.white,
        );

        canvas.drawCircle(
          pt,
          isHovered ? 3.8 : 2.6,
          Paint()..color = points[i].isPositive ? AppTheme.successGreen : AppTheme.dangerRed,
        );
      }
    } else {
      // Candlestick Style
      final candleWidth = (chartWidth / (count * 2.2)).clamp(10.0, 36.0);

      for (int i = 0; i < count; i++) {
        final pt = points[i];
        final center = coords[i];
        final isPos = pt.isPositive;
        final candleColor = isPos ? AppTheme.successGreen : AppTheme.dangerRed;

        final closeAmt = pt.finalAmount;
        final openAmt = (closeAmt - pt.changeAmount).clamp(0.0, double.infinity);
        final highAmt = (max(closeAmt, openAmt) * 1.035);
        final lowAmt = (min(closeAmt, openAmt) * 0.965);

        final highY = padTop + chartHeight * (1.0 - ((highAmt - minAmount) / amountRange).clamp(0.0, 1.0));
        final lowY = padTop + chartHeight * (1.0 - ((lowAmt - minAmount) / amountRange).clamp(0.0, 1.0));
        final openY = padTop + chartHeight * (1.0 - ((openAmt - minAmount) / amountRange).clamp(0.0, 1.0));
        final closeY = center.dy;

        final bodyTop = min(openY, closeY);
        final bodyBottom = max(openY, closeY);
        final bodyHeight = max(4.0, bodyBottom - bodyTop) * progress;

        // Wick
        final wickPaint = Paint()
          ..color = candleColor
          ..strokeWidth = 1.5;
        canvas.drawLine(
          Offset(center.dx, padTop + chartHeight - (padTop + chartHeight - highY) * progress),
          Offset(center.dx, padTop + chartHeight - (padTop + chartHeight - lowY) * progress),
          wickPaint,
        );

        // Body
        final bodyPaint = Paint()
          ..color = candleColor
          ..style = PaintingStyle.fill;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(center.dx - candleWidth / 2, bodyTop, candleWidth, bodyHeight),
            const Radius.circular(2.5),
          ),
          bodyPaint,
        );
      }
    }

    // 5. Draw X-axis date labels
    final labelStyle = TextStyle(
      fontSize: AppTheme.fontXsPlus,
      fontWeight: FontWeight.w600,
      color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium,
    );

    for (int i = 0; i < count; i++) {
      final label = points[i].label;
      final textSpan = TextSpan(text: label, style: labelStyle);
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(coords[i].dx - textPainter.width / 2, padTop + chartHeight + 10),
      );
    }
  }

  String _formatShortAmount(double val) {
    if (val >= 100000) {
      return '${(val / 100000).toStringAsFixed(1)}L';
    } else if (val >= 1000) {
      return '${(val / 1000).toStringAsFixed(1)}k';
    }
    return val.toStringAsFixed(0);
  }

  @override
  bool shouldRepaint(covariant MarketChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.accent != accent ||
        oldDelegate.style != style ||
        oldDelegate.hoveredIndex != hoveredIndex;
  }
}

