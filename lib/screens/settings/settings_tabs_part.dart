part of 'settings_screen.dart';

extension _SettingsTabsPart on _SettingsScreenState {
  Widget _buildAppearanceTab(
    BuildContext context,
    ProductionProvider provider,
    Color accent,
    bool isDark,
  ) {
    final double uiScale = _fontScale.clamp(0.85, 1.30);
    final double sectionGap = (16 * uiScale).roundToDouble();
    final double cardPad = (12 * uiScale).roundToDouble();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Theme & Visual Appearance',
                      style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Customize Light/Dark mode, accent color, and UI font scale.',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.public_rounded, size: 14, color: accent),
                    const SizedBox(width: 6),
                    Text(
                      'English',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: sectionGap),

          // 1. Compact Light vs Dark Mode Cards
          Text(
            'Theme Mode',
            style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 230, maxWidth: 320),
                child: _themeModeCard(
                  context: context,
                  title: 'Light Mode',
                  subtitle: 'High-clarity day interface',
                  icon: Icons.light_mode_rounded,
                  iconColor: Colors.amber.shade700,
                  isSelected: !_isDarkMode,
                  cardBg: AppTheme.slateBackground,
                  accent: accent,
                  pad: cardPad,
                  onTap: () {
                    _updateState(() => _isDarkMode = false);
                    provider.toggleDarkMode(false);
                  },
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 230, maxWidth: 320),
                child: _themeModeCard(
                  context: context,
                  title: 'Dark Mode',
                  subtitle: 'Sleek night interface',
                  icon: Icons.dark_mode_rounded,
                  iconColor: const Color(0xFF818CF8),
                  isSelected: _isDarkMode,
                  cardBg: AppTheme.darkNavy,
                  accent: accent,
                  pad: cardPad,
                  onTap: () {
                    _updateState(() => _isDarkMode = true);
                    provider.toggleDarkMode(true);
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: sectionGap),

          // 2. Preset Accent Colors
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Theme Accent Color (Preset Palette)',
                style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
              ),
              Text(
                'Click any swatch to apply instantly',
                style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Category Filter Chips (All, Light, Dark, Vibrant)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildPaletteCategoryChip('All', 'All Colors (20)'),
                const SizedBox(width: 8),
                _buildPaletteCategoryChip('light', AppStrings.t(_appLanguage, en: 'Light Colors (7)', gu: 'હળવા રંગો (7)', hi: 'हल्के रंग (7)')),
                const SizedBox(width: 8),
                _buildPaletteCategoryChip('dark', AppStrings.t(_appLanguage, en: 'Dark Colors (6)', gu: 'ઘેરા રંગો (6)', hi: 'गहरे रंग (6)')),
                const SizedBox(width: 8),
                _buildPaletteCategoryChip('vibrant', 'Vibrant / Classic (7)'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (ctx) {
              final filteredPresets = _paletteFilter == 'All'
                  ? AppTheme.presetThemeColors
                  : AppTheme.presetThemeColors.where((p) => p['type'] == _paletteFilter).toList();

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: filteredPresets.map((item) {
                  final name = item['name']!;
                  final hex = item['hex']!;
                  final color = AppTheme.parseColor(hex);
                  final isSelected = _themeColorHex.toUpperCase() == hex.toUpperCase();
                  final checkmarkColor = AppTheme.contrastText(color);

                  return InkWell(
                    onTap: () {
                      _updateState(() {
                        _themeColorHex = hex;
                        _hexColorCtrl.text = hex;
                      });
                      provider.setThemeColorHex(hex);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 140,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? color : AppTheme.border(context),
                          width: isSelected ? 2.5 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                )
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black12, width: 0.5),
                            ),
                            child: isSelected
                                ? Icon(Icons.check, size: 16, color: checkmarkColor)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: AppTheme.fontSmPlus,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  hex,
                                  style: TextStyle(fontSize: AppTheme.fontXxs, color: AppTheme.textMuted(context)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 28),

          // 3. Custom Color Input & Color Picker
          Text(
            'Custom Color (Choose Any Color / Color Picker)',
            style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Live Color Chip Preview
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.parseColor(_themeColorHex),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.border(context)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                    )
                  ],
                ),
              ),
              // Hex Text Field
              SizedBox(
                width: 170,
                child: TextField(
                  controller: _hexColorCtrl,
                  decoration: InputDecoration(
                    hintText: '#0066FF',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _applyCustomColor,
                icon: const Icon(Icons.colorize_rounded, size: 16),
                label: const Text('Apply Hex'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: AppTheme.contrastText(accent),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showColorPickerDialog(context, provider),
                icon: const Icon(Icons.palette_rounded, size: 16),
                label: Text(AppStrings.t(_appLanguage, en: 'Open Color Picker', gu: 'કલર પીકર ખોલો', hi: 'रंग चयनकर्ता खोलें')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.surfaceSubtle(context),
                  foregroundColor: AppTheme.textPrimary(context),
                  side: BorderSide(color: AppTheme.border(context)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // 4. Live Preview Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Row(
              children: [
                Icon(Icons.palette_rounded, color: accent, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Theme Active: ${_isDarkMode ? "Dark Mode" : "Light Mode"} with accent color $_themeColorHex',
                        style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Labels & action buttons adapt automatically using contrast-safe rendering to protect readability.',
                        style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: AppTheme.contrastText(accent),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text('Sample Button', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 5. Animated Splash Screen Preview
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkNavy : AppTheme.slateSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFEAB308).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAB308).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_circle_fill_rounded, color: AppTheme.amberBright, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'All Over Task — Animated Splash Screen',
                        style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Watch the luxury animated embroidery hoop, sacred OM emblem, and dynamic database loader.',
                        style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        opaque: false,
                        pageBuilder: (_, __, ___) => const SplashScreen(isReplay: true),
                        transitionsBuilder: (_, animation, __, child) =>
                            FadeTransition(opacity: animation, child: child),
                      ),
                    );
                  },
                  icon: const Icon(Icons.replay_rounded, size: 16),
                  label: const Text('Play Splash Screen', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.amberAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: sectionGap),

          // 6. Font Size & Zoom (Placed Last — Proportional & Overlap-Free)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(
                'Font Size & UI Scale',
                style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${(_fontScale * 100).toStringAsFixed(0)}% Scale',
                  style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: EdgeInsets.all(cardPad),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.format_size_rounded, size: 18, color: AppTheme.slateLight),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Slider(
                        value: _fontScale,
                        min: 0.85,
                        max: 1.30,
                        divisions: 9,
                        activeColor: accent,
                        inactiveColor: AppTheme.border(context),
                        label: '${(_fontScale * 100).toStringAsFixed(0)}%',
                        onChanged: (val) {
                          _updateState(() => _fontScale = val);
                          provider.setFontScale(val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'A',
                      style: TextStyle(
                        fontSize: AppTheme.fontTitle,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _fontPresetChip('Compact (90%)', 0.90, provider),
                    _fontPresetChip('Default (100%)', 1.00, provider),
                    _fontPresetChip('Large (115%)', 1.15, provider),
                    _fontPresetChip('Extra Large (125%)', 1.25, provider),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: AppTheme.border(context)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.remove_red_eye_outlined, size: 15, color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 6),
                    Text(
                      'Preview:',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'OM MAVTAR GROUP — Stitches 1,50,000 × ₹1.25 = ₹1,875',
                        style: TextStyle(
                          fontSize: AppTheme.fontMdPlus,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaletteCategoryChip(String type, String label) {
    final isSelected = _paletteFilter == type;
    final accent = AppTheme.parseColor(_themeColorHex);

    return InkWell(
      onTap: () {
        _updateState(() {
          _paletteFilter = type;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? accent : AppTheme.surfaceSubtle(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? accent : AppTheme.border(context),
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppTheme.fontSmPlus,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppTheme.contrastText(accent) : AppTheme.textSecondary(context),
          ),
        ),
      ),
    );
  }

  Widget _themeModeCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool isSelected,
    required Color cardBg,
    required Color accent,
    required VoidCallback onTap,
    double pad = 12,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: pad, vertical: pad * 0.85),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? accent : AppTheme.border(context),
            width: isSelected ? 2.2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.18),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppTheme.fontBody,
                            fontWeight: FontWeight.bold,
                            color: title.contains('Dark') ? Colors.white : AppTheme.darkNavy,
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Active',
                            style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppTheme.fontXsPlus,
                      color: title.contains('Dark') ? AppTheme.darkTextMuted : AppTheme.slateLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fontPresetChip(String label, double scale, ProductionProvider provider) {
    final isSelected = (_fontScale - scale).abs() < 0.03;
    final hl = AppTheme.boldHighlight(context, Theme.of(context).primaryColor);

    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: AppTheme.fontSmPlus,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppTheme.contrastText(hl) : AppTheme.textPrimary(context),
        ),
      ),
      selected: isSelected,
      selectedColor: hl,
      checkmarkColor: AppTheme.contrastText(hl),
      onSelected: (_) {
        _updateState(() => _fontScale = scale);
        provider.setFontScale(scale);
      },
    );
  }

  // --- General Tab ---
}
