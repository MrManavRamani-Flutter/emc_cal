import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/bank_account_model.dart';
import '../../providers/production_provider.dart';
import '../../widgets/keyboard_dialog_shortcuts.dart';
import '../../widgets/widgets.dart';

import '../../widgets/app_snack_bar.dart';
/// Dedicated screen to manage Bank & UPI accounts (Bank Name, Holder Name, Account No, UPI ID).
/// Selected accounts appear in Payment Mode dropdowns across Expenses & Payments.
class BankAccountsScreen extends StatefulWidget {
  const BankAccountsScreen({super.key});

  @override
  State<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState extends State<BankAccountsScreen> {
  void _openAddEditDialog([BankAccountModel? existing]) {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();

    final bankNameCtrl = TextEditingController(text: existing?.bankName ?? '');
    final holderNameCtrl = TextEditingController(text: existing?.holderName ?? '');
    final accNoCtrl = TextEditingController(text: existing?.accountNumber ?? '');
    final upiCtrl = TextEditingController(text: existing?.upiId ?? '');
    bool isActive = existing?.isActive ?? true;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> submitBank() async {
            if (formKey.currentState?.validate() != true) return;
            final provider = context.read<ProductionProvider>();
            final bank = BankAccountModel(
              id: existing?.id,
              bankName: bankNameCtrl.text.trim().toUpperCase(),
              holderName: holderNameCtrl.text.trim().toUpperCase(),
              accountNumber: accNoCtrl.text.trim(),
              upiId: upiCtrl.text.trim(),
              isActive: isActive,
              createdAt: existing?.createdAt,
            );
            Navigator.of(ctx).pop();
            if (isEdit) {
              await provider.updateBankAccount(bank);
            } else {
              await provider.addBankAccount(bank);
            }
            if (mounted) {
              AppSnackBar.showSuccess(context, message: isEdit
                        ? 'Bank account "${bank.bankName}" updated!'
                        : 'Bank account "${bank.bankName}" added!');
            }
          }

          return KeyboardDialogShortcuts(
            onCancel: () => Navigator.of(ctx).pop(),
            onSubmit: submitBank,
            child: Scaffold(
              backgroundColor: AppTheme.cardBg(ctx),
              appBar: AppBar(
                backgroundColor: AppTheme.cardBg(ctx),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Back (Esc)',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                title: Row(
                  children: [
                    const Icon(Icons.account_balance_rounded, color: AppTheme.primaryBlue, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      isEdit ? 'Edit Bank / UPI Account' : 'Add Bank / UPI Account',
                      style: const TextStyle(fontSize: AppTheme.fontTitle, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Divider(height: 1, color: AppTheme.border(ctx)),
                ),
              ),
              body: SafeArea(
                child: SizedBox.expand(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: SizedBox(
                width: 520,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: bankNameCtrl,
                          autofocus: !isEdit,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: 'Bank Name *',
                            hintText: 'e.g. HDFC BANK, SBI, ICICI BANK',
                            prefixIcon: const Icon(Icons.account_balance_outlined, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            isDense: true,
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? 'Enter bank name' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: holderNameCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: 'Account Holder Name *',
                            hintText: 'e.g. OM MAVTAR GROUP / URVISHBHAI',
                            prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            isDense: true,
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? 'Enter holder name' : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: accNoCtrl,
                                decoration: InputDecoration(
                                  labelText: 'Account Number',
                                  hintText: 'e.g. 50100234567890',
                                  prefixIcon: const Icon(Icons.numbers_rounded, size: 18),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: upiCtrl,
                                decoration: InputDecoration(
                                  labelText: 'UPI ID',
                                  hintText: 'e.g. ommavtar@okaxis',
                                  prefixIcon: const Icon(Icons.qr_code_rounded, size: 18),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AppSwitchCard(
                          titleText: 'Active Status',
                          subtitleText: 'Show this bank/UPI account in payment dropdowns',
                          value: isActive,
                          activeColor: AppTheme.primaryBlue,
                          onChanged: (v) => setDialogState(() => isActive = v),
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
                              child: const Text('Cancel (Esc)'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: submitBank,
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: Text(isEdit ? 'Update Account' : 'Save Account'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryBlue,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      ),
    ).whenComplete(() {
      bankNameCtrl.dispose();
      holderNameCtrl.dispose();
      accNoCtrl.dispose();
      upiCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final banks = provider.bankAccounts;

    return Padding(
      padding: AppTheme.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.account_balance_rounded, color: AppTheme.primaryBlue, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bank & UPI Accounts',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.darkNavy,
                      ),
                    ),
                    Text(
                      'Manage bank name, holder name, account number & UPI ID for instant selection during payments',
                      style: TextStyle(fontSize: AppTheme.fontMd, color: isDark ? AppTheme.darkTextMuted : AppTheme.slateLight),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openAddEditDialog(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Bank / UPI', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: banks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.account_balance_outlined, size: 48, color: isDark ? AppTheme.darkTextMuted : AppTheme.darkTextMuted),
                        const SizedBox(height: 10),
                        const Text('No Bank or UPI accounts added yet.', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () => _openAddEditDialog(),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add First Bank / UPI Account'),
                        ),
                      ],
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.border(context)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.tableHeaderBg(context),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                            border: Border(bottom: BorderSide(color: AppTheme.border(context))),
                          ),
                          child: const Row(
                            children: [
                              SizedBox(width: 36, child: Text('#', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                              Expanded(flex: 2, child: Text('Bank / App Name', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                              Expanded(flex: 2, child: Text('Holder Name', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                              Expanded(flex: 2, child: Text('Account No.', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                              Expanded(flex: 2, child: Text('UPI ID', style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                              SizedBox(width: 78, child: Text('Status', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                              SizedBox(width: 84, child: Text('Actions', textAlign: TextAlign.center, style: TextStyle(fontSize: AppTheme.fontSmPlus, fontWeight: FontWeight.bold))),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.separated(
                            itemCount: banks.length,
                            separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.border(context).withValues(alpha: 0.55)),
                            itemBuilder: (context, idx) {
                              final b = banks[idx];
                              final statusColor = b.isActive ? AppTheme.successGreen : AppTheme.dangerRed;
                              return Container(
                                color: idx.isOdd
                                    ? (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.02))
                                    : Colors.transparent,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 36,
                                      child: Text('${idx + 1}', style: TextStyle(fontSize: AppTheme.fontSmPlus, color: AppTheme.textMuted(context))),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        b.bankName,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: AppTheme.fontMdPlus, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        b.holderName.isEmpty ? '-' : b.holderName,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: AppTheme.fontMd, color: AppTheme.textSecondary(context)),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        b.accountNumber.isEmpty ? '-' : b.accountNumber,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: AppTheme.fontSmPlus, fontFamily: 'monospace', color: AppTheme.textPrimary(context)),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        b.upiId.isEmpty ? '-' : b.upiId,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: AppTheme.fontSmPlus, color: b.upiId.isEmpty ? AppTheme.textMuted(context) : AppTheme.successGreen),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 78,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            b.isActive ? 'ACTIVE' : 'INACTIVE',
                                            style: TextStyle(fontSize: AppTheme.fontXs, fontWeight: FontWeight.bold, color: statusColor),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 84,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          IconButton(
                                            padding: EdgeInsets.zero,
                                            visualDensity: VisualDensity.compact,
                                            constraints: const BoxConstraints(minWidth: 32, minHeight: 28),
                                            icon: const Icon(Icons.edit_outlined, size: 17),
                                            onPressed: () => _openAddEditDialog(b),
                                            tooltip: 'Edit',
                                          ),
                                          IconButton(
                                            padding: EdgeInsets.zero,
                                            visualDensity: VisualDensity.compact,
                                            constraints: const BoxConstraints(minWidth: 32, minHeight: 28),
                                            icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppTheme.dangerRed),
                                            onPressed: () async {
                                              if (b.id == null) return;
                                              final confirm = await showDialog<bool>(
                                                context: context,
                                                builder: (ctx) => AlertDialog(
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                                  title: const Text('Delete Bank / UPI Account?'),
                                                  content: Text('Move "${b.bankName}" (${b.holderName}) to Recycle Bin?'),
                                                  actions: [
                                                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                                                    ElevatedButton(
                                                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerRed, foregroundColor: Colors.white),
                                                      onPressed: () => Navigator.of(ctx).pop(true),
                                                      child: const Text('Delete'),
                                                    ),
                                                  ],
                                                ),
                                              );
                                              if (confirm == true) {
                                                await provider.deleteBankAccount(b.id!);
                                              }
                                            },
                                            tooltip: 'Delete',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
