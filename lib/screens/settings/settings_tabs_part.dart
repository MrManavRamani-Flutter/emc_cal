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
  Widget _buildGeneralTab(
    BuildContext context,
    SettingsModel settings,
    Color accent,
    bool isDark,
  ) {
    // Deduplicate and ensure current default values are present in dropdowns
    final safeRates = settings.availableRates.toSet().toList();
    if (!safeRates.contains(_defaultRate)) {
      safeRates.add(_defaultRate);
    }
    safeRates.sort();

    final safeHeads = settings.availableHeads.toSet().toList();
    if (!safeHeads.contains(_defaultHeads)) {
      safeHeads.add(_defaultHeads);
    }
    safeHeads.sort();

    final dropdownBg = isDark ? AppTheme.slateDark : Colors.white;
    final inputFill = isDark ? AppTheme.darkNavy : AppTheme.slateBackground;
    final borderColor = isDark ? AppTheme.slateMuted : AppTheme.slateBorder;
    final primaryTextColor = isDark ? AppTheme.slateBackground : AppTheme.darkNavy;
    final labelTextColor = isDark ? AppTheme.slateBorder : AppTheme.textSecondary(context);

    InputDecoration inputDecor() => InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          filled: true,
          fillColor: inputFill,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accent, width: 2)),
        );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'General Settings',
                style: TextStyle(fontSize: AppTheme.fontSubheading, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () => _updateState(() => _activeSettingsTab = 1),
                    child: Row(
                      children: [
                        Icon(Icons.palette_outlined, size: 15, color: accent),
                        const SizedBox(width: 4),
                        Text(
                          'Theme & Colors',
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  InkWell(
                    onTap: () => _updateState(() => _activeSettingsTab = 2),
                    child: Row(
                      children: [
                        Icon(Icons.help_outline_rounded, size: 15, color: accent),
                        const SizedBox(width: 4),
                        Text(
                          'Calculation Guide →',
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: accent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Dynamic Company & PDF Profile
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: inputFill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Company & Dynamic PDF Format Profile',
                  style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: primaryTextColor),
                ),
                const SizedBox(height: 4),
                Text(
                  'Used dynamically in all PDF Challans, Invoices & Statements (no hardcoded dummy data).',
                  style: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _companyNameCtrl,
                        style: TextStyle(fontSize: AppTheme.fontBody, color: primaryTextColor),
                        decoration: inputDecor().copyWith(labelText: 'Company Name'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _companyPhoneCtrl,
                        style: TextStyle(fontSize: AppTheme.fontBody, color: primaryTextColor),
                        decoration: inputDecor().copyWith(labelText: 'Company Phone / Mobile'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _companyAddressCtrl,
                        style: TextStyle(fontSize: AppTheme.fontBody, color: primaryTextColor),
                        decoration: inputDecor().copyWith(labelText: 'Company Address (Printed on PDF)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _companyGstCtrl,
                        style: TextStyle(fontSize: AppTheme.fontBody, color: primaryTextColor),
                        decoration: inputDecor().copyWith(labelText: 'Company GST No. (Optional)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _pdfFooterCtrl,
                  style: TextStyle(fontSize: AppTheme.fontBody, color: primaryTextColor),
                  decoration: inputDecor().copyWith(labelText: 'Custom PDF Footer Note (Optional)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SizedBox(height: 20),

          // Two Columns Form
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Default Rate
                    Text('Default Rate', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<double>(
                      initialValue: _defaultRate,
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: inputDecor(),
                      items: safeRates.map((double r) {
                        return DropdownMenuItem<double>(
                          value: r,
                          child: Text(r.toStringAsFixed(2), style: TextStyle(color: primaryTextColor)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) _updateState(() => _defaultRate = val);
                      },
                    ),
                    const SizedBox(height: 18),

                    // Default Heads
                    Text('Default Heads', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: _defaultHeads,
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: inputDecor(),
                      items: safeHeads.map((int h) {
                        return DropdownMenuItem<int>(
                          value: h,
                          child: Text('$h', style: TextStyle(color: primaryTextColor)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) _updateState(() => _defaultHeads = val);
                      },
                    ),
                    const SizedBox(height: 18),

                    // Dates Format
                    Text('Dates Format', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _dateFormat,
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: inputDecor(),
                      items: const [
                        DropdownMenuItem(value: 'Indian (DD-MM-YYYY)', child: Text('Indian (DD-MM-YYYY)')),
                        DropdownMenuItem(value: 'ISO (YYYY-MM-DD)', child: Text('ISO (YYYY-MM-DD)')),
                        DropdownMenuItem(value: 'US (MM-DD-YYYY)', child: Text('US (MM-DD-YYYY)')),
                      ],
                      onChanged: (val) {
                        if (val != null) _updateState(() => _dateFormat = val);
                      },
                    ),
                    const SizedBox(height: 18),

                    // Currency Symbol
                    Text(
                      AppStrings.t(_appLanguage, en: 'Currency Symbol', gu: 'ચલણ પ્રતીક', hi: 'मुद्रा प्रतीक'),
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _currencySymbol,
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: inputDecor(),
                      items: [
                        DropdownMenuItem(
                          value: '₹',
                          child: Text(AppStrings.t(_appLanguage, en: '₹ (Indian Rupee)', gu: '₹ (ભારતીય રૂપિયો)', hi: '₹ (भारतीय रुपया)')),
                        ),
                        const DropdownMenuItem(value: 'Rs.', child: Text('Rs. (Rupees)')),
                        const DropdownMenuItem(value: 'INR', child: Text('INR (Indian Rupee)')),
                      ],
                      onChanged: (val) {
                        if (val != null) _updateState(() => _currencySymbol = val);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 32),

              // Right Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // System Version (Disabled / Read-only)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Software Version', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: isDark ? AppTheme.slateMuted : AppTheme.slateBorder, borderRadius: BorderRadius.circular(4)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lock_rounded, size: 9.5, color: AppTheme.textMuted(context)),
                              const SizedBox(width: 3),
                              Text('Read-only', style: TextStyle(fontSize: AppTheme.fontXxs, fontWeight: FontWeight.bold, color: isDark ? AppTheme.slateBorder : AppTheme.textSecondary(context))),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    MouseRegion(
                      cursor: SystemMouseCursors.forbidden,
                      child: Tooltip(
                        message: 'System fixed version (Read-only)',
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: borderColor, width: 1.2),
                            borderRadius: BorderRadius.circular(8),
                            color: isDark ? AppTheme.darkNavy : AppTheme.slateSurface,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(AppVersion.desktopLabel, style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: primaryTextColor)),
                              Icon(Icons.lock_outline_rounded, size: 14, color: AppTheme.textMuted(context)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Number Format
                    Text('Number Format', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _numberFormat,
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: inputDecor(),
                      items: const [
                        DropdownMenuItem(value: 'Indian (1,00,000)', child: Text('Indian (1,00,000)')),
                        DropdownMenuItem(value: 'International (100,000)', child: Text('International (100,000)')),
                      ],
                      onChanged: (val) {
                        if (val != null) _updateState(() => _numberFormat = val);
                      },
                    ),
                    const SizedBox(height: 18),

                    // Dashboard Auto-Refresh Interval
                    Row(
                      children: [
                        Icon(Icons.sync_rounded, size: 15, color: accent),
                        const SizedBox(width: 5),
                        Text('Dashboard Auto-Refresh Interval', style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: [0, 10, 15, 30, 60, 120].contains(_autoRefreshSeconds) ? _autoRefreshSeconds : 120,
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: inputDecor(),
                      items: const [
                        DropdownMenuItem(value: 120, child: Text('2 Min (120s - Recommended)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 60, child: Text('1 Min (60s)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 30, child: Text('30 Seconds', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 15, child: Text('15 Seconds', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 10, child: Text('10 Seconds (Fast Sync)', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 0, child: Text('Disabled (Manual Only)', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (val) {
                        if (val != null) _updateState(() => _autoRefreshSeconds = val);
                      },
                    ),
                    const SizedBox(height: 18),

                    // Low Production Stitch Alert Threshold
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 15, color: AppTheme.dangerRedDark),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Low Production Red Alert (Min Stitch)',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _lowStitchThresholdCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold),
                      decoration: inputDecor().copyWith(
                        hintText: '300000',
                        helperText: 'Stitches below this limit highlight in Red in Software & PDF',
                        helperStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 16, color: accent),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Edit Confirmation Password',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _editPasswordCtrl,
                  obscureText: _obscurePassword,
                  style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold),
                  decoration: inputDecor().copyWith(
                    hintText: '1234',
                    helperText: 'Required when updating existing saved Production records',
                    helperStyle: TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.textMuted(context)),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword ? 'Show Password' : 'Hide Password',
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 18,
                        color: AppTheme.textMuted(context),
                      ),
                      onPressed: () => _updateState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // WhatsApp Notifications & Upad Receipts Configuration Card
          _buildWhatsAppSettingsCard(
            context,
            settings,
            accent,
            isDark,
            dropdownBg,
            inputFill,
            borderColor,
            primaryTextColor,
            labelTextColor,
            inputDecor,
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsAppSettingsCard(
    BuildContext context,
    SettingsModel settings,
    Color accent,
    bool isDark,
    Color dropdownBg,
    Color inputFill,
    Color borderColor,
    Color primaryTextColor,
    Color labelTextColor,
    InputDecoration Function() inputDecor,
  ) {
    const waGreen = Color(0xFF25D366);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF13202E) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF166534) : const Color(0xFFBBF7D0),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: waGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.chat_bubble_rounded, color: waGreen, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          AppStrings.t(_appLanguage,
                            en: 'WhatsApp Advance Receipts & Alerts',
                            gu: 'WhatsApp ઉપાડ રસીદ અને સૂચના',
                            hi: 'WhatsApp अग्रिम (उपाड़) रसीद व अलर्ट',
                          ),
                          style: TextStyle(
                            fontSize: AppTheme.fontSubheading,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF14532D),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: waGreen.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'NEW FEATURE',
                            style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: waGreen),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppStrings.t(_appLanguage,
                        en: 'Configuration for sending detailed advance payment receipts to employees via WhatsApp',
                        gu: 'કર્મચારીને આપેલ એડવાન્સ ઉપાડની સંપૂર્ણ વિગતવાર રસીદ WhatsApp પર મોકલવા માટેનું સેટઅપ',
                        hi: 'कर्मचारी को दिए गए अग्रिम उपाड़ की विस्तृत रसीद WhatsApp पर भेजने हेतु सेटअप',
                      ),
                      style: TextStyle(
                        fontSize: AppTheme.fontMd,
                        color: isDark ? AppTheme.darkTextMuted : const Color(0xFF166534),
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.visibility_rounded, size: 16, color: waGreen),
                label: Text(AppStrings.t(_appLanguage, en: 'Preview Sample', gu: 'નમૂનો જુઓ', hi: 'नमूना देखें')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: waGreen,
                  side: const BorderSide(color: waGreen),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => _showSampleWhatsAppDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Two column configurations
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: Sender Phone Number
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.contact_phone_outlined, size: 16, color: waGreen),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            AppStrings.t(_appLanguage,
                              en: 'Manager / Owner Mobile Number (Sender Phone) *',
                              gu: 'મેનેજર / માલિકનો મોબાઇલ નંબર (Sender Phone) *',
                              hi: 'मैनेजर / मालिक का मोबाइल नंबर (Sender Phone) *',
                            ),
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _senderPhoneCtrl,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        hintText: AppStrings.t(_appLanguage,
                          en: 'e.g. 9876543210 (Manager Number)',
                          gu: 'દા.ત. 9876543210 (મેનેજર નંબર)',
                          hi: 'उदा. 9876543210 (मैनेजर नंबर)',
                        ),
                        prefixIcon: const Icon(Icons.phone_rounded, color: waGreen),
                        filled: true,
                        fillColor: inputFill,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: waGreen, width: 2)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(_appLanguage,
                        en: 'This number will be included in the advance receipt for contact. If left blank, you will be prompted when sending.',
                        gu: 'આ નંબર ઉપાડ રસીદમાં સંપર્ક તરીકે જોડાશે. જો ખાલી હશે તો મોકલતી વખતે પૂછશે.',
                        hi: 'यह नंबर उपाड़ रसीद में संपर्क के रूप में जुड़ेगा। यदि खाली रहा तो भेजते समय पूछा जाएगा।',
                      ),
                      style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateMedium),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 28),

              // Right: Default Message Language
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.translate_rounded, size: 16, color: waGreen),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            AppStrings.t(_appLanguage,
                              en: 'Default Message Language',
                              gu: 'ડિફૉલ્ટ રસીદ ભાષા',
                              hi: 'डिफ़ॉल्ट रसीद भाषा',
                            ),
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppTheme.fontBody, color: labelTextColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: 'English',
                      dropdownColor: dropdownBg,
                      style: TextStyle(color: primaryTextColor, fontSize: AppTheme.fontBody, fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: inputFill,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: borderColor)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: waGreen, width: 2)),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'English',
                          child: Text(
                            'English (Dear Sir / Madam)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) _updateState(() => _whatsappMessageLanguage = 'English');
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.t(_appLanguage,
                        en: 'Salutation is automatically customized based on employee gender.',
                        gu: 'કર્મચારીના લિંગ અનુસાર સંબોધન આપોઆપ સેટ થશે.',
                        hi: 'कर्मचारी के लिंग अनुसार संबोधन अपने आप सेट होगा।',
                      ),
                      style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateMedium),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),

          // Auto-send Toggle Container (Default: OFF as requested)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkNavy : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Icon(
                  _whatsappAutoSend ? Icons.send_rounded : Icons.touch_app_rounded,
                  color: _whatsappAutoSend ? waGreen : AppTheme.darkTextMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t(_appLanguage,
                          en: 'Auto-send Receipt on Advance Entry',
                          gu: 'ઉપાડ નોંધતાં જ આપોઆપ WhatsApp ખોલો',
                          hi: 'उपाड़ दर्ज करते ही अपने आप WhatsApp खोलें',
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppTheme.fontBody,
                          color: primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _whatsappAutoSend
                            ? AppStrings.t(_appLanguage,
                                en: 'ON: Employee WhatsApp opens immediately when a new advance is saved.',
                                gu: 'ચાલુ (ON): નવો ઉપાડ સેવ થતાં જ કર્મચારીનું WhatsApp સીધું ખૂલશે.',
                                hi: 'चालू (ON): नया उपाड़ सेव होते ही कर्मचारी का WhatsApp तुरंत खुलेगा।',
                              )
                            : AppStrings.t(_appLanguage,
                                en: 'OFF (Default): Advance is saved to database. WhatsApp is sent manually via button.',
                                gu: 'બંધ (OFF): ઉપાડ માત્ર ડેટાબેઝમાં નોંધાશે. WhatsApp મેન્યુઅલ બટનથી જ મોકલાશે.',
                                hi: 'बंद (OFF): उपाड़ सिर्फ डेटाबेस में दर्ज होगा। WhatsApp मैन्युअल बटन से भेजा जाएगा।',
                              ),
                        style: TextStyle(
                          fontSize: AppTheme.fontSmPlus,
                          color: _whatsappAutoSend ? waGreen : (isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                          fontWeight: _whatsappAutoSend ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Switch.adaptive(
                  value: _whatsappAutoSend,
                  activeTrackColor: waGreen.withValues(alpha: 0.5),
                  activeThumbColor: waGreen,
                  onChanged: (val) => _updateState(() => _whatsappAutoSend = val),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // View Sent Message Logs Action Tile
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: waGreen.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: waGreen.withValues(alpha: 0.25)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history_rounded, size: 20, color: waGreen),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.t(_appLanguage,
                            en: 'WhatsApp Sent Message Logs',
                            gu: 'મોકલેલા WhatsApp મેસેજ રેકોર્ડ',
                            hi: 'भेजे गए WhatsApp मैसेज रिकॉर्ड',
                          ),
                          style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold),
                        ),
                        Builder(
                          builder: (ctx) {
                            final logCount = ctx.select<ProductionProvider, int>((p) => p.whatsappLogs.length);
                            return Text(
                              AppStrings.t(_appLanguage,
                                en: 'Total $logCount messages logged',
                                gu: 'કુલ $logCount મેસેજ રેકોર્ડ થયેલ છે',
                                hi: 'कुल $logCount मैसेज रिकॉर्ड हैं',
                              ),
                              style: TextStyle(
                                fontSize: AppTheme.fontSmPlus,
                                color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: waGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 16),
                  label: Text(AppStrings.t(_appLanguage, en: 'View Logs', gu: 'રેકોર્ડ જુઓ', hi: 'लॉग देखें')),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => const WhatsAppHistoryDialog(),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSampleWhatsAppDialog(BuildContext context) {
    final sampleHindi = WhatsAppService.generateUpadMessage(
      language: _whatsappMessageLanguage,
      companyName: 'OM MAVTAR GROUP',
      employeeName: 'Ramesh Patel',
      role: 'Operator',
      gender: 'Male',
      upadAmount: 2000,
      date: DateFormat('dd/MM/yyyy').format(DateTime.now()),
      notes: AppStrings.t(_appLanguage, en: 'Festival Advance (Diwali Advance)', gu: 'તહેવાર એડવાન્સ (દિવાળી ઉપાડ)', hi: 'त्योहार अग्रिम (दिवाली उपाड़)'),
      monthlySalary: 22000,
      totalPendingUpad: 4000,
      remainingSalary: 18000,
      senderPhone: _senderPhoneCtrl.text.trim().isNotEmpty ? _senderPhoneCtrl.text.trim() : '9876543210',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.chat_bubble_rounded, color: Color(0xFF25D366)),
              const SizedBox(width: 10),
              Text(
                AppStrings.t(_appLanguage, en: 'WhatsApp Receipt Sample', gu: 'WhatsApp રસીદ નમૂનો', hi: 'WhatsApp रसीद नमूना'),
                style: const TextStyle(fontSize: AppTheme.fontTitle),
              ),
            ],
          ),
          content: Container(
            width: 500,
            constraints: const BoxConstraints(maxHeight: 450),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFECE5DD),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD1D7DB)),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                sampleHindi,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: AppTheme.fontMdPlus,
                  color: Color(0xFF111B21),
                  height: 1.4,
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(AppStrings.t(_appLanguage, en: 'Close', gu: 'બંધ કરો', hi: 'बंद करें')),
            ),
          ],
        );
      },
    );
  }
}
