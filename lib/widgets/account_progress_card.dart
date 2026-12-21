import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/app_theme.dart';

/// Reusable Account Progress Card used across Dashboard and Production Entry.
/// Renders account branding, revenue, stitches, batches count, and visual progress indicator.
class AccountProgressCard extends StatelessWidget {
  final String accountName;
  final String area;
  final Color color;
  final double totalRevenue;
  final int totalStitches;
  final int batchesCount;
  final String currency;
  final double progressPercent;
  final bool isDark;
  final bool isSelected;
  final bool isTopProducer;
  final VoidCallback? onTap;
  final double? width;

  const AccountProgressCard({
    super.key,
    required this.accountName,
    required this.area,
    required this.color,
    required this.totalRevenue,
    required this.totalStitches,
    required this.batchesCount,
    required this.currency,
    required this.progressPercent,
    required this.isDark,
    this.isSelected = false,
    this.isTopProducer = false,
    this.onTap,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? AppTheme.slateDark : Colors.white;
    final borderColor = isSelected
        ? color
        : (isDark ? AppTheme.slateMuted : AppTheme.slateBorder);
    final textPrimary = isDark ? Colors.white : AppTheme.darkNavy;
    final textMuted = isDark ? AppTheme.darkTextMuted : AppTheme.slateMedium;

    Widget card = Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderColor,
          width: isSelected ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? color.withValues(alpha: isDark ? 0.25 : 0.15)
                : Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: isSelected ? 10 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header: Account Name & Area Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        accountName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTheme.fontLg,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isTopProducer) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppTheme.amberBright, AppTheme.amberAccent]),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.emoji_events_rounded, size: 11, color: Colors.white),
                          SizedBox(width: 3),
                          Text('Top #1', style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      area.isNotEmpty ? area : 'Khata',
                      style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: color),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Revenue & Stitches (Wrap prevents overflow on narrow cards with 4-decimal numbers)
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  '$currency${NumberFormat('#,##,##0.00##').format(totalRevenue)}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFF4ADE80) : AppTheme.successGreenDark,
                  ),
                ),
                Text(
                  '${NumberFormat('#,##,###').format(totalStitches)} st',
                  style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Progress Bar (Percent of Total Stitches)
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (progressPercent / 100.0).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: isDark ? AppTheme.slateMuted : AppTheme.slateSurface,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 6),

          // Footer: Batches Count & Share %
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '$batchesCount Batches',
                  style: TextStyle(fontSize: AppTheme.fontSm, color: textMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${progressPercent.toStringAsFixed(1)}% share',
                  style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: color),
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  softWrap: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: card,
      );
    }

    return card;
  }
}
