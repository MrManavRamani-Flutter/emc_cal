part of 'settings_screen.dart';

extension _SettingsVersionPart on _SettingsScreenState {
  Widget _buildVersionHistoryTab(
    BuildContext context,
    Color accent,
    bool isDark,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.verified_rounded, color: accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'All Over Task — ${AppVersion.display}',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Complete offline version history, release notes, and resolved issues across every build.',
                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _isCheckingUpdates
                      ? null
                      : () async {
                          _updateState(() => _isCheckingUpdates = true);
                          try {
                            final info = await AppUpdaterService.checkForUpdate();
                            if (!context.mounted) return;
                            if (info != null) {
                              await AppUpdaterService.showUpdateDialog(context, info);
                            } else {
                              AppSnackBar.showSuccess(
                                context,
                                message: 'You are on the latest version (${AppVersion.display}).',
                              );
                            }
                          } finally {
                            if (mounted) _updateState(() => _isCheckingUpdates = false);
                          }
                        },
                  icon: _isCheckingUpdates
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.system_update_alt_rounded, size: 15),
                  label: Text(
                    _isCheckingUpdates ? 'Checking...' : 'Check Updates',
                    style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Current: v${AppVersion.version}',
                    style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w800, color: AppTheme.contrastText(accent)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          for (int i = 0; i < AppVersion.releaseHistory.length; i++)
            Builder(builder: (context) {
              final rel = AppVersion.releaseHistory[i];
              final isLatest = i == 0;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkNavy : AppTheme.slateBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isLatest ? accent.withValues(alpha: 0.55) : AppTheme.border(context),
                    width: isLatest ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                rel.version,
                                style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w800, color: accent),
                              ),
                            ),
                            if (isLatest) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.successGreenDark.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'LATEST',
                                  style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.w800, color: AppTheme.successGreenDark),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          'Released: ${rel.date}',
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final item in rel.highlights)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.check_circle_outline_rounded, size: 14, color: AppTheme.successGreenDark),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item,
                                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context), height: 1.3),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _tabItem(String title, int index, Color accent) {
    final isSelected = _activeSettingsTab == index;
    final highlight = AppTheme.boldHighlight(context, accent);
    return InkWell(
      onTap: () {
        _updateState(() => _activeSettingsTab = index);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? highlight : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: AppTheme.fontBody,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            color: isSelected
                ? AppTheme.contrastText(highlight)
                : AppTheme.textMuted(context),
          ),
        ),
      ),
    );
  }

  // --- Calculation Guide & FAQ Tab ---
  Widget _buildFaqAndCalculationTab(
    BuildContext context,
    dynamic settings,
    Color accent,
    bool isDark,
  ) {
    // Parse sandbox inputs
    final testStitch = int.tryParse(_testStitchCtrl.text.replaceAll(',', '').trim()) ?? 0;
    final testRate = double.tryParse(_testRateCtrl.text.trim()) ?? 0.0;
    final testHeads = int.tryParse(_testHeadsCtrl.text.trim()) ?? 0;
    final isImageFormula = settings.stitchFormulaMode == SettingsModel.formulaImageHeadFirst;
    final calc = CalculationEngine.calculate(
      totalStitch: testStitch,
      rate: testRate,
      heads: testHeads,
      stitchDivider: 1000.0,
      formulaMode: settings.stitchFormulaMode,
      headMultiplier: isImageFormula ? _testHeadMultiplier : 1.0,
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.calculate_rounded, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(_appLanguage,
                      en: 'Calculation Formula Guide',
                      gu: 'ગણતરી ફોર્મ્યુલા માર્ગદર્શિકા',
                      hi: 'गणना फॉर्मूला गाइड',
                    ),
                    style: TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                  ),
                  Text(
                    'Complete explanation of how embroidery production math works along with live interactive sandbox',
                    style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 0. Active Calculation Formula Selector (Both Formulas)
          Text(
            'Active Calculation Formula (Select Default)',
            style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _formulaModeCard(
                  context: context,
                  title: 'Formula 1: (Stitch × Head) ÷ 1000 × Rate',
                  badge: 'DEFAULT',
                  subtitle: 'Supports All Head, 1.5 Head & 2 Head modes',
                  isSelected: isImageFormula,
                  accent: accent,
                  onTap: () {
                    context.read<ProductionProvider>().updateSettings(
                          settings.copyWith(stitchFormulaMode: SettingsModel.formulaImageHeadFirst),
                        );
                    AppSnackBar.showSuccess(
                      context,
                      title: 'Formula Updated',
                      message: 'Active formula set to: (Stitch × Head) ÷ 1000 × Stitch Rate',
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _formulaModeCard(
                  context: context,
                  title: 'Formula 2: (Stitch ÷ 1000) × Rate × Heads',
                  badge: 'CLASSIC',
                  subtitle: 'Standard 3-step integer head calculation',
                  isSelected: !isImageFormula,
                  accent: accent,
                  onTap: () {
                    context.read<ProductionProvider>().updateSettings(
                          settings.copyWith(stitchFormulaMode: SettingsModel.formulaClassicDivideFirst),
                        );
                    AppSnackBar.showSuccess(
                      context,
                      title: 'Formula Updated',
                      message: 'Active formula set to: (Stitch ÷ 1000) × Rate × Heads',
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 1. Three Step Formula Cards
          Text(
            '1. How Calculation Works (3-Step Formula)',
            style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Step 1
              Expanded(
                child: _formulaStepCard(
                  context: context,
                  stepNumber: 'Step 1',
                  title: 'Final Stitch',
                  formula: 'Total Stitch ÷ 1,000',
                  desc: 'Machine stitch count ko 1,000 ke standard multiplier se divide karke units banate hain.',
                  example: 'Ex: 3,00,000 ÷ 1000 = 300 Final Stitch',
                  accent: accent,
                  icon: Icons.grain_rounded,
                ),
              ),
              const SizedBox(width: 12),
              // Step 2
              Expanded(
                child: _formulaStepCard(
                  context: context,
                  stepNumber: 'Step 2',
                  title: 'Base Amount (₹)',
                  formula: 'Final Stitch × Rate (₹)',
                  desc: 'Final Stitch ko embroidery rate per unit (e.g. ₹1.25) se multiply kiya jata hai.',
                  example: 'Ex: 300 × ₹1.25 = ₹375.00',
                  accent: accent,
                  icon: Icons.currency_rupee_rounded,
                ),
              ),
              const SizedBox(width: 12),
              // Step 3
              Expanded(
                child: _formulaStepCard(
                  context: context,
                  stepNumber: 'Step 3',
                  title: 'Final Amount (₹)',
                  formula: 'Amount × Machine Heads',
                  desc: 'Base amount ko machine me chal rahe active heads (needles) se multiply kiya jata hai.',
                  example: 'Ex: ₹375.00 × 12 Heads = ₹4,500.00',
                  accent: accent,
                  icon: Icons.precision_manufacturing_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 2. Interactive Live Calculation Sandbox
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.science_rounded, size: 18, color: accent),
                        const SizedBox(width: 8),
                        Text(
                          'Live Calculation Simulator (Khud Test Karein)',
                          style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                        ),
                      ],
                    ),
                    Text(
                      isImageFormula
                          ? 'Formula: (Stitch × Head) ÷ 1000 × Stitch Rate'
                          : 'Formula: (Stitch ÷ 1000) × Rate × Heads',
                      style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
                    ),
                  ],
                ),
                if (isImageFormula) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Head Mode:', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context))),
                      for (final opt in const [
                        (1.0, 'All Head'),
                        (1.5, '1.5 Head'),
                        (2.0, '2 Head'),
                      ])
                        ChoiceChip(
                          label: Text(
                            opt.$2,
                            style: TextStyle(
                              fontSize: AppTheme.fontSm,
                              fontWeight: FontWeight.w600,
                              color: _testHeadMultiplier == opt.$1 ? Colors.white : AppTheme.textPrimary(context),
                            ),
                          ),
                          selected: _testHeadMultiplier == opt.$1,
                          selectedColor: accent,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => _updateState(() => _testHeadMultiplier = opt.$1),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    // Total Stitch Input
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Stitch', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context))),
                          const SizedBox(height: 4),
                          SizedBox(
                            height: 38,
                            child: TextField(
                              controller: _testStitchCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => _updateState(() {}),
                              decoration: const InputDecoration(
                                hintText: '300000',
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Rate Input
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Rate (₹)', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context))),
                          const SizedBox(height: 4),
                          SizedBox(
                            height: 38,
                            child: TextField(
                              controller: _testRateCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: (_) => _updateState(() {}),
                              decoration: const InputDecoration(
                                hintText: '1.25',
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Heads Input
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Heads', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context))),
                          const SizedBox(height: 4),
                          SizedBox(
                            height: 38,
                            child: TextField(
                              controller: _testHeadsCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => _updateState(() {}),
                              decoration: const InputDecoration(
                                hintText: '12',
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Live Calculation Output Strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _outputBadge('Final Stitch', NumberFormat('#,##,###').format(calc.finalStitch.toInt()), accent),
                      const Icon(Icons.arrow_forward_rounded, size: 16, color: AppTheme.slateLight),
                      _outputBadge('Amount', '₹${NumberFormat('#,##,##0.00').format(calc.amount)}', accent),
                      const Icon(Icons.arrow_forward_rounded, size: 16, color: AppTheme.slateLight),
                      _outputBadge(
                        AppStrings.t(_appLanguage, en: 'Final Amount', gu: 'કુલ રકમ', hi: 'कुल रकम'),
                        '₹${NumberFormat('#,##,##0.00').format(calc.finalAmount)}',
                        AppTheme.successGreenDark,
                        isBold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _outputBadge(String label, String value, Color color, {bool isBold = false}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.slateLight, fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 14 : 12.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _formulaModeCard({
    required BuildContext context,
    required String title,
    required String badge,
    required String subtitle,
    required bool isSelected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? accent.withValues(alpha: 0.10) : AppTheme.surfaceSubtle(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? accent : AppTheme.border(context),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? accent : AppTheme.textMuted(context),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: AppTheme.fontMdPlus,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected ? accent : AppTheme.border(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: AppTheme.fontXxs,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : AppTheme.textMuted(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formulaStepCard({
    required BuildContext context,
    required String stepNumber,
    required String title,
    required String formula,
    required String desc,
    required String example,
    required Color accent,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4)),
                child: Text(
                  stepNumber,
                  style: const TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
              Icon(icon, size: 16, color: accent),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              formula,
              style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent),
            ),
          ),
          const SizedBox(height: 6),
          Text(desc, style: TextStyle(fontSize: AppTheme.fontXsPlus, color: AppTheme.textSecondary(context), height: 1.3)),
          const SizedBox(height: 6),
          Text(example, style: const TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.w600, color: AppTheme.successGreenDark)),
        ],
      ),
    );
  }
  // --- Appearance Tab ---
  void _updateState(VoidCallback fn) => _updateState(fn);
}
