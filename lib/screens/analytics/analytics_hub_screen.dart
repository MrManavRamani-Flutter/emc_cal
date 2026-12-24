import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/production_provider.dart';
import 'analytics_screen.dart';
import 'excel_export_screen.dart';
import 'karigar_performance_screen.dart';

/// Unified Analytics & Excel Report Export Hub
class AnalyticsHubScreen extends StatefulWidget {
  final int initialTab;
  const AnalyticsHubScreen({super.key, this.initialTab = 0});

  @override
  State<AnalyticsHubScreen> createState() => _AnalyticsHubScreenState();
}

class _AnalyticsHubScreenState extends State<AnalyticsHubScreen> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant AnalyticsHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabIndex = widget.initialTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final accent = AppTheme.parseColor(provider.settings.themeColorHex);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
          ),
          child: Row(
            children: [
              _tabPill(
                label: 'Analytics & Charts',
                icon: Icons.bar_chart_rounded,
                selected: _tabIndex == 0,
                accent: accent,
                onTap: () => setState(() => _tabIndex = 0),
              ),
              const SizedBox(width: 10),
              _tabPill(
                label: 'Excel & Report Export',
                icon: Icons.table_view_rounded,
                selected: _tabIndex == 1,
                accent: accent,
                onTap: () => setState(() => _tabIndex = 1),
              ),
              const SizedBox(width: 10),
              _tabPill(
                label: 'Karigar Ranking',
                icon: Icons.emoji_events_rounded,
                selected: _tabIndex == 2,
                accent: accent,
                onTap: () => setState(() => _tabIndex = 2),
              ),
            ],
          ),
        ),
        Expanded(
          child: _tabIndex == 0
              ? const AnalyticsScreen()
              : (_tabIndex == 1 ? const ExcelExportScreen() : const KarigarPerformanceScreen()),
        ),
      ],
    );
  }

  Widget _tabPill({
    required String label,
    required IconData icon,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? accent.withValues(alpha: 0.5) : AppTheme.border(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: selected ? accent : AppTheme.textSecondary(context)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontBody,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? accent : AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
