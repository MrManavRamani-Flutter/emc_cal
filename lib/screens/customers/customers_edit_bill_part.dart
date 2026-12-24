part of 'customers_screen.dart';

extension _CustomersEditBillPart on _CustomersScreenState {
  void _openEditCustomerBillDialog(CustomerBillModel existingBill) {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final billNoController = TextEditingController(text: existingBill.billNo);
    final amountController = TextEditingController(text: existingBill.totalAmount.toStringAsFixed(2));
    final paidAmountController = TextEditingController(text: existingBill.paidAmount.toStringAsFixed(2));
    final descController = TextEditingController(text: existingBill.notes);
    DateTime billDate = existingBill.date;

    final formKey = GlobalKey<FormState>();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            final totalAmt = double.tryParse(amountController.text.trim()) ?? 0.0;
            final currentPaid = double.tryParse(paidAmountController.text.trim()) ?? 0.0;
          final currentDue = (totalAmt - currentPaid).clamp(0.0, double.infinity);

          return Scaffold(
            backgroundColor: AppTheme.cardBg(ctx),
            appBar: AppBar(
              backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.indigoAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_note_rounded, color: AppTheme.indigoAccent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.t(lang, en: 'Edit Bill & Payment Status', gu: 'બિલ અને ચૂકવણી સુધારો', hi: 'बिल और भुगतान संशोधित करें'),
                          style: TextStyle(
                            fontSize: AppTheme.fontTitle,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                          ),
                        ),
                        Text(
                          'Party: ${existingBill.customerName} • Current: ${existingBill.paymentStatus.toUpperCase()}',
                          style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            body: SafeArea(
              child: SizedBox.expand(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: SizedBox(
              width: 500,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bill No & Date
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: billNoController,
                              style: TextStyle(fontSize: AppTheme.fontLg, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                              decoration: InputDecoration(
                                labelText: '${AppStrings.t(lang, en: 'Bill No', gu: 'બિલ નંબર', hi: 'बिल नंबर')} *',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              ),
                              validator: (val) => val == null || val.trim().isEmpty ? 'Enter bill no' : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: billDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2035),
                                );
                                if (picked != null) {
                                  setDialogState(() => billDate = picked);
                                }
                              },
                              icon: const Icon(Icons.calendar_today_rounded, size: 15),
                              label: Text(DateFormat('dd-MM-yyyy').format(billDate)),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Total Bill Amount
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(
                          fontSize: AppTheme.fontTitle,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                        ),
                        decoration: InputDecoration(
                          labelText: '${AppStrings.t(lang, en: 'Total Bill Amount (₹)', gu: 'કુલ બિલ રકમ (₹)', hi: 'कुल बिल राशि (₹)')} *',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Enter amount';
                          final num = double.tryParse(val.trim());
                          if (num == null || num <= 0) return 'Invalid amount';
                          return null;
                        },
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 14),

                      // Quick Payment Status Presets
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.t(lang, en: 'Quick Preset:', gu: 'ઝડપી પસંદગી:', hi: 'त्वरित विकल्प:'),
                            style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextSecondary : AppTheme.slateMedium),
                          ),
                          Text(
                            currentPaid <= 0
                                ? AppStrings.t(lang, en: '⏳ Unpaid', gu: '⏳ પૂરું બાકી', hi: '⏳ पूरा बकाया')
                                : (currentPaid >= totalAmt
                                    ? AppStrings.t(lang, en: '🟢 Full Paid', gu: '🟢 પૂરું ચૂકતે', hi: '🟢 पूरा चुकता')
                                    : AppStrings.t(lang, en: '🟡 Partial', gu: '🟡 અંશતઃ જમા', hi: '🟡 आंशिक जमा')),
                            style: TextStyle(
                              fontSize: AppTheme.fontSm,
                              fontWeight: FontWeight.bold,
                              color: currentPaid <= 0 ? AppTheme.dangerRed : (currentPaid >= totalAmt ? AppTheme.successGreen : AppTheme.amberBright),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: currentPaid <= 0 ? AppTheme.dangerRed.withValues(alpha: 0.15) : null,
                                side: BorderSide(color: currentPaid <= 0 ? AppTheme.dangerRed : Colors.grey.shade400, width: currentPaid <= 0 ? 2 : 1),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.hourglass_bottom_rounded, size: 16),
                              onPressed: () {
                                setDialogState(() {
                                  paidAmountController.text = '0.00';
                                });
                              },
                              label: Text(
                                AppStrings.t(lang, en: 'Unpaid (Full Due)', gu: 'પૂરું બાકી (Unpaid)', hi: 'पूरा बकाया (Unpaid)'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTheme.fontMd,
                                  color: currentPaid <= 0 ? AppTheme.dangerRed : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: currentPaid >= totalAmt && totalAmt > 0 ? AppTheme.successGreen.withValues(alpha: 0.15) : null,
                                side: BorderSide(color: currentPaid >= totalAmt && totalAmt > 0 ? AppTheme.successGreen : Colors.grey.shade400, width: currentPaid >= totalAmt && totalAmt > 0 ? 2 : 1),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.check_circle_rounded, size: 16),
                              onPressed: () {
                                setDialogState(() {
                                  paidAmountController.text = totalAmt.toStringAsFixed(2);
                                });
                              },
                              label: Text(
                                AppStrings.t(lang, en: 'Full Payment', gu: 'પૂરું ચૂકતે (Full Paid)', hi: 'पूर्ण भुगतान (Paid)'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTheme.fontMd,
                                  color: currentPaid >= totalAmt && totalAmt > 0 ? AppTheme.successGreen : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Custom Paid Amount Input
                      TextFormField(
                        controller: paidAmountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) {
                          final t = (v ?? '').trim();
                          if (t.isNotEmpty && (double.tryParse(t) ?? -1) < 0) {
                            return 'Enter valid amount >= 0';
                          }
                          return null;
                        },
                        style: const TextStyle(
                          fontSize: AppTheme.fontSubheading,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.successGreen,
                        ),
                        decoration: InputDecoration(
                          labelText: AppStrings.t(lang,
                              en: 'Received Amount (₹)',
                              gu: 'જમા થયેલ રકમ (₹) - તમારી મરજી મુજબ રકમ લખો',
                              hi: 'प्राप्त राशि (₹) - इच्छानुसार राशि दर्ज करें'),
                          prefixText: '₹ ',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 12),

                      // Live Math Breakdown Box
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(AppStrings.t(lang, en: 'Total Invoiced', gu: 'કુલ બિલ રકમ', hi: 'कुल बिल राशि'), style: const TextStyle(fontSize: AppTheme.fontXs, color: Colors.grey)),
                                Text('₹${NumberFormat('#,##,##0.00##').format(totalAmt)}', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(AppStrings.t(lang, en: 'Received', gu: 'જમા રકમ', hi: 'प्राप्त राशि'), style: const TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.successGreen)),
                                Text('₹${NumberFormat('#,##,##0.00##').format(currentPaid)}', style: const TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: AppTheme.successGreen)),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(AppStrings.t(lang, en: 'Pending Due', gu: 'બાકી રકમ', hi: 'बकाया राशि'), style: TextStyle(fontSize: AppTheme.fontXs, color: currentDue > 0 ? AppTheme.dangerRed : AppTheme.successGreen)),
                                Text('₹${NumberFormat('#,##,##0.00##').format(currentDue)}', style: TextStyle(fontSize: AppTheme.fontMd, fontWeight: FontWeight.bold, color: currentDue > 0 ? AppTheme.dangerRed : AppTheme.successGreen)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Notes / Description
                      TextFormField(
                        controller: descController,
                        maxLines: 2,
                        validator: (_) => null,
                        style: TextStyle(fontSize: AppTheme.fontBody, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                        decoration: InputDecoration(
                          labelText: AppStrings.t(lang, en: 'Notes / Description', gu: 'નોંધ / કામ વિગત', hi: 'नोट्स / विवरण'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'રદ્દ करें')),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: () async {
                              if (formKey.currentState?.validate() != true) return;
                              final billNo = billNoController.text.trim();
                              final totalAmtVal = double.tryParse(amountController.text.trim()) ?? 0.0;
                              final paidAmtVal = (double.tryParse(paidAmountController.text.trim()) ?? 0.0).clamp(0.0, totalAmtVal);
                              final desc = descController.text.trim();

                              Navigator.of(ctx).pop();

                              final updated = existingBill.copyWith(
                                billNo: billNo,
                                date: billDate,
                                totalAmount: totalAmtVal,
                                paidAmount: paidAmtVal,
                                paymentStatus: paidAmtVal >= totalAmtVal && totalAmtVal > 0
                                    ? 'Paid'
                                    : (paidAmtVal > 0 ? 'Partial' : 'Unpaid'),
                                notes: desc,
                              );

                              await provider.updateCustomerBill(updated);

                              if (mounted) {
                                AppSnackBar.showWarning(context, message: 'Bill #$billNo updated! Status: ${updated.paymentStatus.toUpperCase()} (Due: ₹${updated.remainingAmount.toStringAsFixed(2)})');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.indigoAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text(
                              AppStrings.t(lang, en: 'Save Changes', gu: 'ફેરફાર સાચવો', hi: 'परिवर्तन सहेजें'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }

}
