part of 'customers_screen.dart';

extension _CustomersDialogsPart on _CustomersScreenState {
  void _openRecordCustomerPaymentDialog(CustomerBillModel bill) {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final remaining = bill.remainingAmount;
    final payAmountController = TextEditingController(
      text: remaining > 0 ? remaining.toStringAsFixed(2) : bill.totalAmount.toStringAsFixed(2),
    );
    final refController = TextEditingController();
    String selectedMode = 'Bank / UPI';
    DateTime payDate = DateTime.now();
    final activeBanks = provider.activeBankAccounts;
    int? selectedBankId = activeBanks.isNotEmpty ? activeBanks.first.id : null;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final enteredVal = double.tryParse(payAmountController.text.trim()) ?? 0.0;
          return AlertDialog(
            backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.payments_rounded, color: AppTheme.successGreen, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.t(lang, en: 'Record Payment from Customer', gu: 'ગ્રાહક પાસેથી રકમ જમા કરો', hi: 'ग्राहक से भुगतान दर्ज करें'),
                        style: TextStyle(
                          fontSize: AppTheme.fontTitle,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                        ),
                      ),
                      Text(
                        'Bill #${bill.billNo} • Party: ${bill.customerName}',
                        style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Amount breakdown header
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkSurfaceSubtle : AppTheme.slateSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.t(lang, en: 'Total Bill', gu: 'કુલ બિલ', hi: 'कुल बिल'), style: TextStyle(fontSize: AppTheme.fontSm, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight)),
                            Text('₹${NumberFormat('#,##,##0.00##').format(bill.totalAmount)}', style: const TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(AppStrings.t(lang, en: 'Received', gu: 'જમા રકમ', hi: 'प्राप्त'), style: const TextStyle(fontSize: AppTheme.fontSm, color: AppTheme.successGreen)),
                            Text('₹${NumberFormat('#,##,##0.00##').format(bill.paidAmount)}', style: const TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: AppTheme.successGreen)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(AppStrings.t(lang, en: 'Remaining Due', gu: 'બાકી રકમ', hi: 'बकाया राशि'), style: TextStyle(fontSize: AppTheme.fontSm, color: remaining > 0 ? AppTheme.dangerRed : AppTheme.successGreen)),
                            Text('₹${NumberFormat('#,##,##0.00##').format(remaining)}', style: TextStyle(fontSize: AppTheme.fontLg, fontWeight: FontWeight.bold, color: remaining > 0 ? AppTheme.dangerRed : AppTheme.successGreen)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (remaining <= 0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.amberBright),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              AppStrings.t(lang,
                                  en: 'This bill is 100% PAID. If this was a mistake, click to edit back to Unpaid.',
                                  gu: 'આ બિલ સંપૂર્ણ ચૂકતે (Paid) છે. જો ભૂલથી ચૂકતે થયું હોય તો બાકી (Unpaid) કરવા ક્લિક કરો.',
                                  hi: 'यह बिल पूर्ण चुकता है। यदि गलती से हुआ है, तो बकाया (Unpaid) करने के लिए क्लिक करें।'),
                              style: const TextStyle(fontSize: AppTheme.fontSmPlus, color: Color(0xFF78350F), fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.amberBright,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                            icon: const Icon(Icons.edit_note_rounded, size: 16),
                            label: Text(
                              AppStrings.t(lang, en: 'Edit to Unpaid', gu: 'બાકી કરો (Edit)', hi: 'बकाया करें (Edit)'),
                              style: const TextStyle(fontSize: AppTheme.fontSm, fontWeight: FontWeight.bold),
                            ),
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _openEditCustomerBillDialog(bill);
                            },
                          ),
                        ],
                      ),
                    ),

                  // Quick presets
                  Wrap(
                    spacing: 8,
                    children: [
                      if (remaining > 0)
                        ActionChip(
                          avatar: const Icon(Icons.check_circle_rounded, size: 15, color: AppTheme.successGreen),
                          backgroundColor: AppTheme.successGreen.withValues(alpha: 0.12),
                          side: const BorderSide(color: AppTheme.successGreen),
                          label: Text(
                            AppStrings.t(lang,
                                en: 'Full Payment: ₹${remaining.toStringAsFixed(2)}',
                                gu: '🟢 પૂરું ચૂકતે: ₹${remaining.toStringAsFixed(2)}',
                                hi: '🟢 पूरा चुकता: ₹${remaining.toStringAsFixed(2)}'),
                            style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold, color: Color(0xFF047857)),
                          ),
                          onPressed: () {
                            setDialogState(() {
                              payAmountController.text = remaining.toStringAsFixed(2);
                            });
                          },
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.refresh_rounded, size: 15, color: AppTheme.slateLight),
                        label: Text(
                          AppStrings.t(lang, en: 'Clear', gu: 'સાફ કરો', hi: 'साफ़ करें'),
                          style: const TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () {
                          setDialogState(() {
                            payAmountController.clear();
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Payment Amount input
                  TextField(
                    controller: payAmountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(
                      fontSize: AppTheme.fontTitle,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                    ),
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang,
                          en: 'Payment Amount to Collect (₹)',
                          gu: 'જમા કરવાની રકમ (₹)',
                          hi: 'जमा करने की राशि (₹)'),
                      prefixText: '₹ ',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 8),

                  // Live payment breakdown feedback
                  if (enteredVal > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: enteredVal >= remaining
                            ? AppTheme.successGreen.withValues(alpha: 0.12)
                            : AppTheme.amberBright.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: enteredVal >= remaining ? AppTheme.successGreen : AppTheme.amberBright,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            enteredVal >= remaining ? Icons.check_circle_rounded : Icons.hourglass_bottom_rounded,
                            size: 16,
                            color: enteredVal >= remaining ? AppTheme.successGreenDark : AppTheme.amberAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              enteredVal >= remaining
                                  ? (enteredVal > remaining
                                      ? AppStrings.t(lang,
                                          en: '✅ Bill will be fully paid! Extra/Advance: ₹${(enteredVal - remaining).toStringAsFixed(2)}',
                                          gu: '✅ બિલ સંપૂર્ણ ચૂકતે થશે! વધારે/એડવાન્સ: ₹${(enteredVal - remaining).toStringAsFixed(2)}',
                                          hi: '✅ बिल पूर्ण चुकता होगा! अतिरिक्त: ₹${(enteredVal - remaining).toStringAsFixed(2)}')
                                      : AppStrings.t(lang,
                                          en: '✅ Bill will be marked as FULLY PAID',
                                          gu: '✅ બિલ પૂરું ચૂકતે (FULL PAID) થઈ જશે',
                                          hi: '✅ बिल पूर्ण चुकता (FULL PAID) हो जाएगा'))
                                  : AppStrings.t(lang,
                                      en: '🟡 Remaining Due after this payment: ₹${(remaining - enteredVal).toStringAsFixed(2)}',
                                      gu: '🟡 આ જમા થયા પછી બાકી રહેશે: ₹${(remaining - enteredVal).toStringAsFixed(2)}',
                                      hi: '🟡 इस भुगतान के बाद बकाया रहेगा: ₹${(remaining - enteredVal).toStringAsFixed(2)}'),
                              style: TextStyle(
                                fontSize: AppTheme.fontSmPlus,
                                fontWeight: FontWeight.bold,
                                color: enteredVal >= remaining ? const Color(0xFF047857) : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),

                  // Mode & Date
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: selectedMode,
                          decoration: InputDecoration(
                            labelText: AppStrings.t(lang, en: 'Payment Mode', gu: 'ચૂકવણી રીત', hi: 'भुगतान माध्यम'),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: ['Bank / UPI', 'Cash', 'Cheque', 'RTGS / NEFT']
                              .map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: AppTheme.fontBody))))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setDialogState(() => selectedMode = val);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: payDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setDialogState(() => payDate = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_today_rounded, size: 14),
                        label: Text(DateFormat('dd-MM-yyyy').format(payDate), style: const TextStyle(fontSize: AppTheme.fontMd)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Bank / UPI Account selector when not Cash
                  if (selectedMode != 'Cash') ...[
                    DropdownButtonFormField<int?>(
                      isExpanded: true,
                      initialValue: activeBanks.any((b) => b.id == selectedBankId) ? selectedBankId : null,
                      decoration: InputDecoration(
                        labelText: 'Bank / UPI Account (${activeBanks.length} Available)',
                        prefixIcon: const Icon(Icons.account_balance_rounded, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: activeBanks.isEmpty
                          ? const [
                              DropdownMenuItem<int?>(
                                value: null,
                                child: Text('No Bank/UPI saved — Add from Bank & UPI menu', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppTheme.fontMdPlus)),
                              ),
                            ]
                          : activeBanks
                              .map((b) => DropdownMenuItem<int?>(
                                    value: b.id,
                                    child: Text(b.displayLabel, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppTheme.fontMdPlus)),
                                  ))
                              .toList(),
                      onChanged: (val) => setDialogState(() => selectedBankId = val),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Reference / Notes
                  TextField(
                    controller: refController,
                    style: TextStyle(fontSize: AppTheme.fontBody, color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy),
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang, en: 'Reference / Cheque No / Notes', gu: 'સંદર્ભ / ચેક નંબર / નોંધ', hi: 'संदर्भ / चेक नंबर / नोट'),
                      hintText: 'e.g. UPI Ref #123456 or Cheque #8910',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
              ),
              ElevatedButton(
                onPressed: () async {
                  final payVal = double.tryParse(payAmountController.text.trim()) ?? 0.0;
                  if (payVal <= 0) return;

                  Navigator.of(ctx).pop();

                  final selectedBank = activeBanks.where((b) => b.id == selectedBankId).firstOrNull;
                  final rawRef = refController.text.trim();
                  final finalNotes = (selectedMode != 'Cash' && selectedBank != null)
                      ? (rawRef.isEmpty ? 'Bank/UPI: ${selectedBank.displayLabel}' : '$rawRef • Bank/UPI: ${selectedBank.displayLabel}')
                      : rawRef;

                  final payment = CustomerPaymentModel(
                    billId: bill.id,
                    customerId: bill.customerId,
                    customerName: bill.customerName,
                    amount: payVal,
                    date: payDate,
                    paymentMode: selectedMode,
                    notes: finalNotes,
                  );

                  await provider.recordCustomerPayment(payment);

                  if (mounted) {
                    AppSnackBar.showSuccess(context, message: 'Payment of ₹${payVal.toStringAsFixed(2)} collected from ${bill.customerName}!');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  enteredVal >= remaining && remaining > 0
                      ? AppStrings.t(lang, en: 'Full Payment Done', gu: 'સંપૂર્ણ ચૂકતે જમા', hi: 'पूर्ण भुगतान जमा')
                      : AppStrings.t(lang, en: 'Record Payment', gu: 'ચૂકવણી જમા કરો', hi: 'भुगतान जमा करें'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openQuickReceivePaymentDialog() {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final allBills = provider.customerBills;
    final unpaidBills = allBills.where((b) => !b.isPaid).toList();

    if (allBills.isEmpty) {
      AppSnackBar.showWarning(context, message: 'No bills found. Create a bill first.');
      return;
    }

    if (unpaidBills.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, color: AppTheme.successGreen),
              SizedBox(width: 8),
              Text('All Bills are Fully Paid!'),
            ],
          ),
          content: const Text(
            'There are no pending or unpaid customer bills currently. All existing bills are marked as PAID.\n\nIf any bill should be unpaid, go to "Invoices & Bills Register" and click the Edit (✏️) button to change its status back to Unpaid.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    if (unpaidBills.length == 1) {
      _openRecordCustomerPaymentDialog(unpaidBills.first);
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppTheme.darkCardBg : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.successGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.payments_rounded, color: AppTheme.successGreen, size: 22),
            ),
            const SizedBox(width: 12),
            Text(
              AppStrings.t(lang, en: 'Select Pending Bill to Receive Payment', gu: 'જમા લેવા માટે બાકી બિલ પસંદ કરો', hi: 'भुगतान जमा करने के लिए बकाया बिल चुनें'),
              style: TextStyle(
                fontSize: AppTheme.fontTitle,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t(lang,
                    en: 'Select the customer bill you are collecting payment for:',
                    gu: 'જે બિલની રકમ જમા થઈ રહી છે તે બિલ પસંદ કરો:',
                    hi: 'जिस बिल का भुगतान जमा हो रहा है उसे चुनें:'),
                style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: (unpaidBills.length * 76.0).clamp(76.0, 360.0),
                child: ListView.separated(
                  itemCount: unpaidBills.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? AppTheme.darkBorder : AppTheme.slateSurface),
                  itemBuilder: (c, i) {
                    final b = unpaidBills[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              b.customerName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontLg),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('#${b.billNo}', style: const TextStyle(fontFamily: 'monospace', fontSize: AppTheme.fontMd, color: AppTheme.skyBlue)),
                        ],
                      ),
                      subtitle: Text('Date: ${DateFormat('dd-MM-yyyy').format(b.date)} • Total: ₹${NumberFormat('#,##,##0.00##').format(b.totalAmount)}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Remaining Due', style: TextStyle(fontSize: AppTheme.fontXs, color: AppTheme.dangerRed)),
                          Text(
                            '₹${NumberFormat('#,##,##0.00##').format(b.remainingAmount)}',
                            style: const TextStyle(fontSize: AppTheme.fontBody, fontWeight: FontWeight.bold, color: AppTheme.dangerRed),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openRecordCustomerPaymentDialog(b);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCustomer(CustomerModel cust) async {
    final provider = context.read<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            const Icon(Icons.delete_forever_rounded, color: AppTheme.dangerRedDark),
            const SizedBox(width: 8),
            Text(AppStrings.t(lang, en: 'Delete Customer?', gu: 'ગ્રાહક કાઢી નાખવો?', hi: 'ग्राहक हटाएं?')),
          ],
        ),
        content: Text('Are you sure you want to delete customer "${cust.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.t(lang, en: 'Cancel', gu: 'રદ કરો', hi: 'रद्द करें')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRedDark, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.t(lang, en: 'Delete', gu: 'કાઢી નાખો', hi: 'हटाएं')),
          ),
        ],
      ),
    );

    if (confirm == true && cust.id != null) {
      await provider.deleteCustomer(cust.id!);
      if (mounted) {
        AppSnackBar.showSuccess(context, message: 'Customer "${cust.name}" deleted.');
      }
    }
  }

  void _confirmDeleteBill(CustomerBillModel bill) async {
    final provider = context.read<ProductionProvider>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: AppTheme.dangerRedDark),
            SizedBox(width: 8),
            Text('Delete Bill?'),
          ],
        ),
        content: Text('Are you sure you want to delete Bill #${bill.billNo} (₹${bill.totalAmount.toStringAsFixed(2)})?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRedDark, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && bill.id != null) {
      await provider.deleteCustomerBill(bill.id!);
      if (mounted) {
        AppSnackBar.showSuccess(context, message: 'Bill #${bill.billNo} deleted.');
      }
    }
  }

  Widget _buildPartBody(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final lang = provider.settings.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final customers = provider.customers;
    final bills = provider.customerBills;
    final payments = provider.customerPayments;

    final totalBilled = provider.totalCustomerBilled;
    final totalReceived = provider.totalCustomerReceived;
    final totalDue = provider.totalCustomerDue;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkScaffoldBg : AppTheme.slateBackground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCardBg : Colors.white,
              border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.indigoAccent.withValues(alpha: isDark ? 0.25 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.people_alt_rounded, color: AppTheme.indigoAccent, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.t(lang,
                            en: 'Customers & Parties (Jobwork Ledger)',
                            gu: 'ગ્રાહક અને પાર્ટી ખાતાવહી (જોબવર્ક બિલિંગ)',
                            hi: 'ग्राहक एवं पार्टी बहीखाता (जॉबवर्क बिलिंग)'),
                        style: TextStyle(
                          fontSize: AppTheme.fontSubheading,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        AppStrings.t(lang,
                            en: 'Customer directory, invoices, jobwork billings and partial / full payment collections',
                            gu: 'ગ્રાહક વિગત, ચલણ બિલ, અંશતઃ કે પૂરી રકમ જમા અને બાકી ઉઘરાણી હિસાબ',
                            hi: 'ग्राहक सूची, बिल, आंशिक अथवा पूर्ण भुगतान और बकाया वसूली हिसाब'),
                        style: TextStyle(
                          fontSize: AppTheme.fontSm,
                          color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_billStatusFilter != 'ALL' || _searchController.text.trim().isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () {
                          _searchController.clear();
                          _updateState(() {
                            _billStatusFilter = 'ALL';
                            _currentPage = 1;
                          });
                        },
                        icon: const Icon(Icons.filter_alt_off_rounded, size: 14, color: AppTheme.dangerRedDark),
                        label: Text(
                          AppStrings.t(lang, en: 'Clear Filters', gu: 'ફિલ્ટર સાફ કરો', hi: 'फ़िल्टर साफ़ करें'),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerRedDark, fontSize: AppTheme.fontMd),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          backgroundColor: isDark ? const Color(0xFF450A0A).withValues(alpha: 0.4) : AppTheme.dangerRedLight,
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _openAddCustomerDialog(),
                      icon: const Icon(Icons.person_add_rounded, size: 15, color: AppTheme.indigoAccent),
                      label: Text(
                        AppStrings.t(lang, en: 'Add Customer', gu: 'ગ્રાહક ઉમેરો', hi: 'ग्राहक जोड़ें'),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.indigoAccent, fontSize: AppTheme.fontMd),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openCreateCustomerBillDialog(),
                      icon: const Icon(Icons.receipt_long_rounded, size: 15),
                      label: Text(
                        AppStrings.t(lang, en: 'New Bill / Invoice', gu: 'નવું બિલ', hi: 'नया बिल'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.indigoAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openQuickReceivePaymentDialog(),
                      icon: const Icon(Icons.payments_rounded, size: 15),
                      label: Text(
                        AppStrings.t(lang, en: 'Receive Payment', gu: '+ રકમ જમા નોંધો', hi: '+ भुगतान जमा करें'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.successGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Body (Virtualized Sliver Layout)
          Expanded(
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (ctx, _) {
                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: AppTheme.pagePadding,
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // 4 KPI Summary Cards
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final isWide = constraints.maxWidth > 900;
                      final kpi1 = _buildKpiCard(
                        title: AppStrings.t(lang, en: 'Total Billed (Revenue)', gu: 'કુલ બિલ રકમ (આવક)', hi: 'कुल बिल राशि (आय)'),
                        value: '₹${NumberFormat('#,##,##0.00##').format(totalBilled)}',
                        icon: Icons.receipt_long_rounded,
                        color: AppTheme.infoBlue,
                        bgColor: isDark ? const Color(0xFF1E3A8A).withValues(alpha: 0.3) : AppTheme.primaryBlueLight,
                        isDark: isDark,
                      );
                      final kpi2 = _buildKpiCard(
                        title: AppStrings.t(lang, en: 'Total Received / Paid', gu: 'કુલ જમા મળેલ રકમ', hi: 'कुल प्राप्त भुगतान'),
                        value: '₹${NumberFormat('#,##,##0.00##').format(totalReceived)}',
                        icon: Icons.check_circle_rounded,
                        color: AppTheme.successGreen,
                        bgColor: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.3) : AppTheme.successGreenLight,
                        isDark: isDark,
                      );
                      final kpi3 = _buildKpiCard(
                        title: AppStrings.t(lang, en: 'Total Remaining Due', gu: 'કુલ બાકી ઉઘરાણી', hi: 'कुल बकाया बाकी'),
                        value: '₹${NumberFormat('#,##,##0.00##').format(totalDue)}',
                        icon: Icons.pending_actions_rounded,
                        color: AppTheme.dangerRed,
                        bgColor: isDark ? const Color(0xFF7F1D1D).withValues(alpha: 0.3) : AppTheme.dangerRedLight,
                        isDark: isDark,
                      );
                      final kpi4 = _buildKpiCard(
                        title: AppStrings.t(lang, en: 'Active Customers', gu: 'કુલ ગ્રાહકો / પાર્ટીઓ', hi: 'सक्रिय ग्राहक'),
                        value: '${customers.length} Parties',
                        icon: Icons.store_rounded,
                        color: const Color(0xFF8B5CF6),
                        bgColor: isDark ? const Color(0xFF4C1D95).withValues(alpha: 0.3) : const Color(0xFFF5F3FF),
                        isDark: isDark,
                      );

                      if (isWide) {
                        return Row(
                          children: [
                            Expanded(child: kpi1),
                            const SizedBox(width: 14),
                            Expanded(child: kpi2),
                            const SizedBox(width: 14),
                            Expanded(child: kpi3),
                            const SizedBox(width: 14),
                            Expanded(child: kpi4),
                          ],
                        );
                      } else {
                        return Column(
                          children: [
                            Row(children: [Expanded(child: kpi1), const SizedBox(width: 14), Expanded(child: kpi2)]),
                            const SizedBox(height: 14),
                            Row(children: [Expanded(child: kpi3), const SizedBox(width: 14), Expanded(child: kpi4)]),
                          ],
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  // Compact Single-Line Tab Navigation
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCardBg : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.slateBorder),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: AppTheme.indigoAccent,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppTheme.fontMd),
                      tabs: [
                        Tab(
                          height: 34,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.people_alt_rounded, size: 15),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Party Directory (${customers.length})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Tab(
                          height: 34,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.receipt_long_rounded, size: 15),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Invoices & Bills (${bills.length})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Tab(
                          height: 34,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.history_rounded, size: 15),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Payment Receipts (${payments.length})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
                          // Active Tab Content (Virtualized Sliver)
                          if (_tabController.index == 0)
                            _buildCustomersTabSliver(customers, bills, isDark, lang)
                          else if (_tabController.index == 1)
                            _buildBillsTabSliver(bills, isDark, lang)
                          else
                            _buildPaymentsTabSliver(payments, bills, isDark, lang),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
