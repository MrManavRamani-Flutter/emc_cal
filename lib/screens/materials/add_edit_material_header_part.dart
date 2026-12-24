part of 'add_edit_material_dialog.dart';

extension _AddEditMaterialHeaderPart on _AddEditMaterialDialogState {
  Widget _buildTopHeaderBar(BuildContext context, Color accent, bool isDark, bool isEditing) {
    return Row(
      children: [
        Tooltip(
          message: AppStrings.get('back', context.read<ProductionProvider>().settings.appLanguage),
          child: InkWell(
            onTap: _handleCancel,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: AppSvgIcon.back(size: 20, color: AppTheme.textPrimary(context)),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent.withValues(alpha: 0.25), accent.withValues(alpha: 0.08)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.3)),
          ),
          child: Icon(Icons.receipt_long_rounded, size: 22, color: accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing
                    ? AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Edit Purchase Material Entry', gu: 'ખરીદી મટીરીયલ એડિટ', hi: 'खरीद सामग्री प्रविष्टि संपादित करें')
                    : AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'New Material Purchase Challan & Inward Bill', gu: 'નવું કાચો માલ ખરીદી ચલણ બિલ', hi: 'नया कच्चा माल खरीद चालान बिल'),
                style: TextStyle(
                  fontSize: AppTheme.fontDisplay,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(context),
                  letterSpacing: -0.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage),
                  en: 'Raw materials purchased from supplier (Dhaga, Sequence, Beads) • Multi-product purchase bill payable to vendor',
                  gu: 'સપ્લાયર પાસેથી કાચા માલની ખરીદી (દોરા, સીક્વન્સ, મોતી) • વેપારીને ચૂકવવાપાત્ર ખરીદી બિલ',
                  hi: 'सप्लायर से कच्चा माल खरीद (धागा, सीक्वेंस, मोती) • सप्लायर को देय खरीद बिल'),
                style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textMuted(context)),
              ),
            ],
          ),
        ),

        // Live Total Badge on Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSubtle(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage),
                  en: 'Purchase Bill: ',
                  gu: 'કુલ ખરીદી બિલ: ',
                  hi: 'कुल खरीद बिल: '),
                style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
              ),
              Text(
                '₹ ${_AddEditMaterialDialogState.currencyFormatter.format(grandTotalBill)}',
                style: const TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.w900, color: AppTheme.successGreenDark),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        if (MaterialOcrService.isSupported && !isEditing) ...[
          OutlinedButton.icon(
            onPressed: _isScanning ? null : _onScanChallanPressed,
            icon: _isScanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.document_scanner_outlined, size: 18),
            label: Text(_isScanning ? 'Scanning...' : 'Scan Challan'),
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(color: accent.withValues(alpha: 0.55)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(width: 10),
        ],

        OutlinedButton(
          onPressed: _handleCancel,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.textMuted(context),
            side: BorderSide(color: AppTheme.border(context)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
        ),
        const SizedBox(width: 10),

        ElevatedButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.check_circle_rounded, size: 18),
          label: Text(isEditing
              ? AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Update Purchase Challan', gu: 'ખરીદી ચલણ અપડેટ', hi: 'खरीद चालान अपडेट करें')
              : AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: 'Save Purchase Challan', gu: 'ખરીદી ચલણ સાચવો', hi: 'खरीद चालान सहेजें')),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.successGreenDark,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildScanAnalysisCard(BuildContext context, ProductionProvider provider, Color accent, bool isDark) {
    final borderColor = AppTheme.border(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textMuted = AppTheme.textMuted(context);

    if (_isScanning) {
      final pct = (_scanProgress * 100).round();
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.14 : 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Analyzing Challan Image${_lastScanImageName != null ? " ($_lastScanImageName)" : ""}...',
                    style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$pct%',
                    style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _scanProgress,
                minHeight: 7,
                backgroundColor: borderColor,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _scanStageLabel,
              style: TextStyle(fontSize: AppTheme.fontMd, color: textMuted),
            ),
          ],
        ),
      );
    }

    final parsed = _lastScanResult;
    if (parsed == null) return const SizedBox.shrink();

    final supplierText = _supplierNameCtrl.text.trim();
    final challanText = _challanNoCtrl.text.trim();
    final missingFields = <String>[];

    int totalChecks = 3; // Supplier, Challan No, Date
    int completedChecks = 0;

    if (supplierText.isNotEmpty) {
      completedChecks++;
    } else {
      missingFields.add('Shop / Supplier Name is missing');
    }

    if (challanText.isNotEmpty) {
      completedChecks++;
    } else {
      missingFields.add('Challan / Bill No. is missing');
    }

    if (parsed.date != null) {
      completedChecks++;
    } else {
      missingFields.add('Challan Date was not detected in image (using selected date)');
    }

    if (parsed.items.isEmpty && _items.every((it) => it.productNameCtrl.text.trim().isEmpty)) {
      totalChecks += 1;
      missingFields.add('No product / item rows detected — add items below');
    } else {
      for (int i = 0; i < _items.length; i++) {
        final it = _items[i];
        totalChecks += 3;
        if (it.productNameCtrl.text.trim().isNotEmpty) {
          completedChecks++;
        } else {
          missingFields.add('Item #${i + 1}: Product Name is missing');
        }
        final q = double.tryParse(it.qtyCtrl.text.trim()) ?? 0;
        if (q > 0) {
          completedChecks++;
        } else {
          missingFields.add('Item #${i + 1}: Quantity is missing');
        }
        final r = double.tryParse(it.rateCtrl.text.trim()) ?? 0;
        if (r > 0) {
          completedChecks++;
        } else {
          missingFields.add('Item #${i + 1}: Rate (₹) is missing');
        }
      }
    }

    final completionRatio = totalChecks > 0 ? (completedChecks / totalChecks).clamp(0.0, 1.0) : 0.0;
    final completionPct = (completionRatio * 100).round();
    final isComplete = missingFields.isEmpty;
    final statusColor = isComplete ? AppTheme.successGreenDark : Colors.amber.shade700;

    final uniqueProducts = _items
        .map((e) => e.productNameCtrl.text.trim().toUpperCase())
        .where((name) => name.isNotEmpty)
        .toSet();
    final masterProductNames = provider.materialProducts.map((p) => p.name.trim().toUpperCase()).toSet();
    final matchedMasterCount = _items
        .where((e) => masterProductNames.contains(e.productNameCtrl.text.trim().toUpperCase()))
        .length;

    final supplierStatus = supplierText.isEmpty
        ? 'Missing'
        : (parsed.matchedSupplier != null ? 'Matched Master Supplier' : 'New Supplier (not in master)');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isComplete ? Icons.verified_rounded : Icons.analytics_outlined,
                  size: 17,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Challan Scan Analysis${_lastScanImageName != null ? " • $_lastScanImageName" : ""}',
                      style: TextStyle(fontSize: AppTheme.fontBodyLg, fontWeight: FontWeight.bold, color: textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$completedChecks of $totalChecks fields verified ($completionPct% complete)',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, color: textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  isComplete ? '100% Complete' : '$completionPct% • ${missingFields.length} Missing',
                  style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
              const SizedBox(width: 6),
              TextButton(
                onPressed: () => _updateState(() => _showRawOcrPreview = !_showRawOcrPreview),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _showRawOcrPreview ? 'Hide OCR' : 'Raw OCR',
                  style: TextStyle(fontSize: AppTheme.fontSmPlus, color: accent, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                onPressed: () => _updateState(() {
                  _lastScanResult = null;
                  _lastScanImageName = null;
                  _showRawOcrPreview = false;
                }),
                icon: Icon(Icons.close_rounded, size: 17, color: textMuted),
                tooltip: 'Dismiss Scan Summary',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: completionRatio,
              minHeight: 6,
              backgroundColor: borderColor,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 12),

          // Key Metrics Wrap (responsive, zero horizontal scroll)
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = constraints.maxWidth >= 700
                  ? (constraints.maxWidth - 30) / 4
                  : (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Shop / Supplier',
                    value: supplierText.isEmpty ? 'Not Detected' : supplierText,
                    subtitle: supplierStatus,
                    color: supplierText.isEmpty
                        ? AppTheme.dangerRedDark
                        : (parsed.matchedSupplier != null ? AppTheme.successGreenDark : Colors.amber.shade700),
                  ),
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Products & Data Items',
                    value: '${uniqueProducts.length} Products • ${_items.length} Items',
                    subtitle: matchedMasterCount > 0
                        ? '$matchedMasterCount matched Master'
                        : '${parsed.items.length} extracted from OCR',
                    color: _items.isEmpty ? Colors.amber.shade700 : accent,
                  ),
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Challan # & Date',
                    value: challanText.isEmpty ? 'Challan # Missing' : '#$challanText',
                    subtitle: DateFormat('dd-MM-yyyy').format(_selectedDate),
                    color: challanText.isEmpty ? AppTheme.dangerRedDark : AppTheme.successGreenDark,
                  ),
                  _buildAnalysisMetricTile(
                    width: tileWidth,
                    label: 'Detected Total',
                    value: '₹${_AddEditMaterialDialogState.currencyFormatter.format(grandTotalBill)}',
                    subtitle: parsed.totalAmount != null
                        ? 'Bill Total: ₹${_AddEditMaterialDialogState.currencyFormatter.format(parsed.totalAmount!)}'
                        : 'Calculated from items',
                    color: AppTheme.successGreenDark,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Missing Fields / Readiness Box
          if (missingFields.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: isDark ? 0.12 : 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 15, color: Colors.amber.shade700),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Missing / Needs Attention (${missingFields.length}):',
                          style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: Colors.amber.shade800),
                        ),
                      ),
                      if (_items.length > 1 && _items.any(_isItemCompletelyBlank) && _items.any((it) => !_isItemCompletelyBlank(it)))
                        TextButton.icon(
                          onPressed: _pruneCompletelyBlankExtraItems,
                          icon: const Icon(Icons.cleaning_services_rounded, size: 13),
                          label: const Text('Remove Empty Rows', style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold)),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.amber.shade800,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...missingFields.map(
                    (msg) => Padding(
                      padding: const EdgeInsets.only(left: 21, top: 2),
                      child: Text('• $msg', style: TextStyle(fontSize: AppTheme.fontSmPlus, color: textPrimary)),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.successGreenDark.withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.successGreenDark.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, size: 16, color: AppTheme.successGreenDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All shop, challan & item fields are complete — ready to save!',
                      style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.w600, color: textPrimary),
                    ),
                  ),
                ],
              ),
            ),

          if (_showRawOcrPreview) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 150),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle(context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  parsed.rawText.trim().isEmpty ? '(No raw text extracted)' : parsed.rawText.trim(),
                  style: TextStyle(fontSize: AppTheme.fontSm, fontFamily: 'monospace', color: textMuted),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnalysisMetricTile({
    required double width,
    required String label,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w600, color: AppTheme.textMuted(context)),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.w500, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // 1. Challan & Supplier Header Card
  Widget _buildChallanHeaderCard(BuildContext context, ProductionProvider provider, Color accent, bool isDark) {
    final hintColor = AppTheme.hintColor(context);

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.storefront_rounded, size: 17, color: accent),
              ),
              const SizedBox(width: 10),
              Text(
                AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: '1. Challan & Supplier Details', gu: '૧. ચલાન અને સપ્લાયર વિગત', hi: '1. चालान एवं सप्लायर विवरण'),
                style: TextStyle(
                  fontSize: AppTheme.fontBodyLg,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                  letterSpacing: -0.1,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: accent.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.link_rounded, size: 13, color: accent),
                    const SizedBox(width: 4),
                    Text(
                      'Common Supplier for all items below',
                      style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Fields Grid: Date, Challan #, Supplier Name, Notes
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Picker
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppStrings.get('challanDate', context.read<ProductionProvider>().settings.appLanguage)} *',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle(context),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: AppTheme.border(context)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, size: 15, color: accent),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('dd-MM-yyyy').format(_selectedDate),
                              style: TextStyle(
                                fontSize: AppTheme.fontBody,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Challan No
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppStrings.get('challanNo', context.read<ProductionProvider>().settings.appLanguage)} *',
                      style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _challanNoCtrl,
                      style: TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Challan # is required' : null,
                      decoration: InputDecoration(
                        hintText: AppStrings.t(context.read<ProductionProvider>().settings.appLanguage,
                            en: 'e.g. 1086, CH-4091', gu: 'દા.ત. 1086, CH-4091', hi: 'उदा. 1086, CH-4091'),
                        hintStyle: TextStyle(color: hintColor, fontSize: AppTheme.fontMd),
                        prefixIcon: const Icon(Icons.receipt_rounded, size: 17),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Supplier Name (Picker & Master Add)
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${AppStrings.get('supplierParty', context.read<ProductionProvider>().settings.appLanguage)} *',
                          style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                        ),
                        InkWell(
                          onTap: _openAddNewSupplierDialog,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_circle_outline_rounded, size: 12, color: accent),
                                const SizedBox(width: 3),
                                Text(
                                  AppStrings.get('newPartyMaster', context.read<ProductionProvider>().settings.appLanguage),
                                  style: TextStyle(fontSize: AppTheme.fontXsPlus, fontWeight: FontWeight.bold, color: accent),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SearchableSupplierPicker(
                      suppliers: provider.suppliers,
                      selectedSupplierName: _supplierNameCtrl.text,
                      onSelected: (supplier) {
                        _updateState(() {
                          _supplierNameCtrl.text = supplier.name;
                        });
                      },
                      onAddNew: _openAddNewSupplierDialog,
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Supplier's Saved Products Catalog (1-click auto-fill)
          if (_supplierNameCtrl.text.trim().isNotEmpty) ...[
            Builder(
              builder: (context) {
                final catalog = provider.getCatalogForSupplier(_supplierNameCtrl.text);
                if (catalog.isEmpty) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.1 : 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accent.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.flash_on_rounded, size: 15, color: accent),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${_supplierNameCtrl.text.trim()} — Products (${catalog.length}) • Tap to auto-fill:',
                              style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: catalog.map((sp) {
                          return ActionChip(
                            avatar: Icon(Icons.add_circle_outline_rounded, size: 14, color: accent),
                            label: Text(
                              '${sp.productName} (${sp.category}) • ₹${DecimalUtils.format(sp.rate, minDecimals: 2)}/${sp.unit}'
                              '${sp.mm > 0 ? " • ${DecimalUtils.format(sp.mm)}mm" : ""}'
                              '${sp.mtr > 0 ? " • ${DecimalUtils.format(sp.mtr)}m" : ""}',
                              style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                            ),
                            backgroundColor: AppTheme.cardBg(context),
                            side: BorderSide(color: accent.withValues(alpha: 0.35)),
                            onPressed: () => _quickAddSupplierProduct(sp),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  // 2. Items Section Header
  Widget _buildItemsSectionHeader(BuildContext context, Color accent) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.inventory_2_rounded, size: 17, color: accent),
        ),
        const SizedBox(width: 10),
        Text(
          AppStrings.t(context.select<ProductionProvider, String>((p) => p.settings.appLanguage), en: '2. Challan Items & Products', gu: '૨. ચલાનની પ્રોડક્ટ્સ', hi: '2. चालान उत्पाद एवं सामग्री'),
          style: TextStyle(
            fontSize: AppTheme.fontBodyLg,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
            letterSpacing: -0.1,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${_items.length} ${_items.length == 1 ? "Product" : "Products"} Added',
            style: TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold, color: accent),
          ),
        ),
        const Spacer(),
        ElevatedButton.icon(
          onPressed: () => _addItem(),
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('Add Item', style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMdPlus)),
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
    );
  }

  // Individual Product Item Card
}
