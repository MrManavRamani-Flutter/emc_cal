part of 'settings_screen.dart';

extension _SettingsGeneralPart on _SettingsScreenState {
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
                      key: ValueKey('default_rate_$_defaultRate'),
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
                      key: ValueKey('default_heads_$_defaultHeads'),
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
                      key: ValueKey('date_format_$_dateFormat'),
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
                      key: ValueKey('currency_symbol_$_currencySymbol'),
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
                      key: ValueKey('number_format_$_numberFormat'),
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
                      key: ValueKey('auto_refresh_$_autoRefreshSeconds'),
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
